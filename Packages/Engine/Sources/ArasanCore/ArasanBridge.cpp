//
//  ArasanBridge.cpp
//  Точка входа в движок вместо его arasanx.cpp.
//

#include "include/ArasanCore.h"

#include "types.h"
#include "attacks.h"
#include "bitutil.h"
#include "board.h"
#include "globals.h"
#include "options.h"
#include "protocol.h"
#include "search.h"

#include <atomic>
#include <cerrno>
#include <cstdio>
#include <cstring>
#include <iostream>
#include <string>

extern "C" {
#include <fcntl.h>
#include <pthread.h>
#include <unistd.h>
}

namespace {

int toEngine[2]   = {-1, -1};   // пишем мы, читает движок
int fromEngine[2] = {-1, -1};   // пишет движок, читаем мы

std::FILE *responses = nullptr;
std::atomic<bool> running{false};

/// Поиск рекурсивен, а потоку по умолчанию на iOS выдают полмегабайта стека.
/// Свои потоки движок настраивает сам, этот — наша забота.
constexpr std::size_t kStackSize = 8 * 1024 * 1024;

struct Config {
    std::string nnuePath;
    int threads;
    int hashSizeMB;
};

/// Повторяет инициализацию из main() движка, без разбора аргументов
void *runEngine(void *raw) {
    Config *config = static_cast<Config *>(raw);

    BitUtils::init();
    Board::init();

    // false, nullptr — не читать файл настроек: его негде держать,
    // а true, true — «размер памяти и число потоков заданы нами»
    if (!globals::initOptions(false, nullptr, true, true)) {
        delete config;
        return nullptr;
    }

    globals::options.search.nnueFile = config->nnuePath;
    globals::options.search.ncpus = config->threads;
    globals::options.search.hash_table_size =
        static_cast<std::size_t>(config->hashSizeMB) * 1024 * 1024;

    // книга, дебютная база и запись партий ищут файлы рядом с исполняемым
    // файлом — в бандле их нет, и нам они не нужны
    globals::options.book.book_enabled = false;
    globals::options.book.eco_enabled = false;
    globals::options.games.store_games = false;
    globals::options.learning.position_learning = false;

    Attacks::init();
    Search::init();

    if (!globals::initGlobals()) {
        globals::cleanupGlobals();
        delete config;
        return nullptr;
    }

    delete config;

    Board board;
    Protocol protocol(board, false, false, true, true);

    // возвращается только по команде quit
    protocol.poll(globals::polling_terminated);

    globals::cleanupGlobals();
    return nullptr;
}

} // namespace

int arasan_start(const char *nnuePath, int threads, int hashSizeMB) {
    bool expected = false;
    if (!running.compare_exchange_strong(expected, true)) {
        return ArasanStartAlreadyRunning;
    }

    // Движок считает отсутствие сети фатальной ошибкой и вызывает exit().
    // Проверяем сами, пока падение ещё можно превратить в код возврата.
    if (nnuePath == nullptr || ::access(nnuePath, R_OK) != 0) {
        running = false;
        return ArasanStartNetworkNotFound;
    }

    if (::pipe(toEngine) != 0) {
        running = false;
        return ArasanStartPipeFailed;
    }
    if (::pipe(fromEngine) != 0) {
        ::close(toEngine[0]);
        ::close(toEngine[1]);
        running = false;
        return ArasanStartPipeFailed;
    }

    // Подмена стандартных потоков. После этого всё, что процесс пишет
    // в дескриптор 1, попадает к нам — включая print() из Swift.
    if (::dup2(toEngine[0], STDIN_FILENO) < 0 ||
        ::dup2(fromEngine[1], STDOUT_FILENO) < 0) {
        running = false;
        return ArasanStartPipeFailed;
    }

    // Движок рассчитывает на небуферизованный обмен
    ::setbuf(stdin, nullptr);
    ::setbuf(stdout, nullptr);
    std::cout.rdbuf()->pubsetbuf(nullptr, 0);
    std::cin.rdbuf()->pubsetbuf(nullptr, 0);

    responses = ::fdopen(fromEngine[0], "r");
    if (responses == nullptr) {
        running = false;
        return ArasanStartPipeFailed;
    }

    Config *config = new Config{std::string(nnuePath), threads, hashSizeMB};

    pthread_attr_t attributes;
    pthread_attr_init(&attributes);
    pthread_attr_setstacksize(&attributes, kStackSize);
    pthread_attr_setdetachstate(&attributes, PTHREAD_CREATE_DETACHED);

    pthread_t thread;
    int created = pthread_create(&thread, &attributes, runEngine, config);
    pthread_attr_destroy(&attributes);

    if (created != 0) {
        delete config;
        running = false;
        return ArasanStartThreadFailed;
    }

    return ArasanStartOK;
}

void arasan_send(const char *command) {
    if (command == nullptr || toEngine[1] < 0) {
        return;
    }

    std::string line(command);
    line += '\n';

    std::size_t sent = 0;
    while (sent < line.size()) {
        ssize_t written = ::write(toEngine[1], line.data() + sent, line.size() - sent);
        if (written <= 0) {
            if (written < 0 && errno == EINTR) {
                continue;
            }
            return;
        }
        sent += static_cast<std::size_t>(written);
    }
}

void arasan_set_strength(int strength) {
    if (strength < 0) strength = 0;
    if (strength > 100) strength = 100;
    // Поиск сверяется с этим значением на каждой итерации, так что
    // смена силы подхватывается и между ходами, и во время раздумий.
    globals::options.search.strength = strength;
}

int arasan_read_line(char *buffer, int capacity) {
    if (responses == nullptr || buffer == nullptr || capacity <= 1) {
        return -1;
    }

    if (std::fgets(buffer, capacity, responses) == nullptr) {
        return -1;
    }

    int length = static_cast<int>(std::strlen(buffer));
    while (length > 0 && (buffer[length - 1] == '\n' || buffer[length - 1] == '\r')) {
        buffer[--length] = '\0';
    }
    return length;
}
