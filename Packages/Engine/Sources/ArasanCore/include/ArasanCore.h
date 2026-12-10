//
//  ArasanCore.h
//  Мост к движку Arasan: си-совместимый интерфейс поверх протокола UCI.
//
//  Движок написан как отдельная программа и общается через стандартные
//  потоки. На iOS отдельный процесс создать нельзя, поэтому движок живёт
//  в нашем процессе, а дескрипторы 0 и 1 подменены на каналы внутри него.
//

#ifndef ARASAN_CORE_H
#define ARASAN_CORE_H

#ifdef __cplusplus
extern "C" {
#endif

/// Коды возврата arasan_start
typedef enum {
    ArasanStartOK              =  0,
    ArasanStartAlreadyRunning  = -1,
    ArasanStartNetworkNotFound = -2,
    ArasanStartPipeFailed      = -3,
    ArasanStartThreadFailed    = -4
} ArasanStartResult;

/// Поднимает движок и запускает его цикл на отдельном потоке.
///
/// Вызывать один раз за время жизни процесса: движок хранит состояние
/// в глобальных переменных и второго экземпляра не допускает.
///
/// nnuePath   — абсолютный путь к файлу нейросети (проверяется до старта,
///              потому что сам движок при неудаче убивает процесс)
/// threads    — число потоков поиска
/// hashSizeMB — размер хеш-таблицы, минимум 4
int arasan_start(const char *nnuePath, int threads, int hashSizeMB);

/// Отправляет движку команду UCI. Перевод строки добавляется сам.
void arasan_send(const char *command);

/// Сила игры по внутренней шкале движка: 0 — минимум, 100 — полная.
///
/// Шкала UCI_Elo — линейное переименование этой, где нулю соответствует
/// 1000. Поэтому всё, что слабее тысячи по подписи, доступно только отсюда.
void arasan_set_strength(int strength);

/// Читает одну строку ответа, блокируясь до её появления.
/// Возвращает длину строки без перевода, либо -1 если поток закрыт.
int arasan_read_line(char *buffer, int capacity);

#ifdef __cplusplus
}
#endif

#endif
