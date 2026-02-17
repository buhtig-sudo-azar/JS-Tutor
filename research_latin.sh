#!/bin/bash
# =============================================================================
# research_latin.sh - Латинский тренажёр (крылатые фразы)
# Версия с постоянным хранилищем в папке рядом со скриптом,
# регистронезависимым вводом, полным кодом, автоматическим освобождением порта,
# исправленной логикой добавления слов, удалением дублей, переводом/произношением,
# выпадающими подсказками при вводе слова, поддержкой перевода фраз,
# автоматической миграцией данных и кнопкой-паучком для прокрутки вверх.
# Исправлена ошибка BrokenPipeError в Python-сервере и обновление подсказок.
# =============================================================================

set -e  # Прерывать выполнение при любой ошибке

# ---------- Конфигурация ----------
SERVER_HOST="localhost"
SERVER_PORT="8080"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"          # Директория, где лежит скрипт
SCRIPT_NAME="$(basename "$0")"                         # Имя скрипта
DATA_HOME="$SCRIPT_DIR/latin_trainer_data"             # Папка для данных рядом со скриптом
DATA_FILE="data.json"                                  # Имя файла данных
TMP_DATA="/tmp/$DATA_FILE"                             # Временная копия для сервера

# ---------- Создание папки для данных и начального файла, если их нет ----------
mkdir -p "$DATA_HOME"

if [ ! -f "$DATA_HOME/$DATA_FILE" ]; then
    echo "📁 Создаю начальный файл данных в $DATA_HOME/$DATA_FILE"
    cat > "$DATA_HOME/$DATA_FILE" <<'EOF'
{
  "phrases": [
    {"text": "Veni, vidi, vici", "translation": "пришёл, увидел, победил"},
    {"text": "Alea iacta est", "translation": "жребий брошен"},
    {"text": "Carpe diem", "translation": "лови день"},
    {"text": "Cogito ergo sum", "translation": "мыслю, следовательно существую"},
    {"text": "In vino veritas", "translation": "истина в вине"},
    {"text": "Memento mori", "translation": "помни о смерти"},
    {"text": "Vox populi, vox Dei", "translation": "глас народа, глас Божий"},
    {"text": "Per aspera ad astra", "translation": "через тернии к звёздам"},
    {"text": "Divide et impera", "translation": "разделяй и властвуй"},
    {"text": "Sic transit gloria mundi", "translation": "так проходит мирская слава"}
  ],
  "dictionary": {
    "puella": {"lemma": "puella", "stem": "puell", "declension": "1", "translation": "девочка", "pronunciation": "пуэ́лля"},
    "servus": {"lemma": "servus", "stem": "serv", "declension": "2", "translation": "раб", "pronunciation": "сэ́рвус"},
    "rex": {"lemma": "rex", "stem": "reg", "declension": "3", "translation": "царь", "pronunciation": "рэкс"},
    "lex": {"lemma": "lex", "stem": "leg", "declension": "3", "translation": "закон", "pronunciation": "лэкс"},
    "ager": {"lemma": "ager", "stem": "agr", "declension": "2", "translation": "поле", "pronunciation": "а́гэр"},
    "dominus": {"lemma": "dominus", "stem": "domin", "declension": "2", "translation": "господин", "pronunciation": "до́минус"},
    "bellum": {"lemma": "bellum", "stem": "bell", "declension": "2n", "translation": "война", "pronunciation": "бэ́ллюм"},
    "tempus": {"lemma": "tempus", "stem": "tempor", "declension": "3", "translation": "время", "pronunciation": "тэ́мпус"},
    "homo": {"lemma": "homo", "stem": "homin", "declension": "3", "translation": "человек", "pronunciation": "хо́мо"},
    "dies": {"lemma": "dies", "stem": "di", "declension": "5", "translation": "день", "pronunciation": "ди́эс"},
    "alea": {"lemma": "alea", "stem": "ale", "declension": "1", "translation": "жребий", "pronunciation": "а́леа"},
    "iacta": {"lemma": "iacta", "stem": "iact", "declension": "1", "translation": "брошенный", "pronunciation": "я́кта"},
    "vinum": {"lemma": "vinum", "stem": "vin", "declension": "2n", "translation": "вино", "pronunciation": "ви́нум"},
    "veritas": {"lemma": "veritas", "stem": "veritat", "declension": "3", "translation": "истина", "pronunciation": "вэ́ритас"},
    "mors": {"lemma": "mors", "stem": "mort", "declension": "3", "translation": "смерть", "pronunciation": "морс"},
    "vox": {"lemma": "vox", "stem": "voc", "declension": "3", "translation": "голос", "pronunciation": "вокс"},
    "populus": {"lemma": "populus", "stem": "popul", "declension": "2", "translation": "народ", "pronunciation": "по́пулюс"},
    "deus": {"lemma": "deus", "stem": "de", "declension": "2", "translation": "бог", "pronunciation": "дэ́ус"},
    "aspera": {"lemma": "aspera", "stem": "asper", "declension": "1", "translation": "тернии", "pronunciation": "а́спэра"},
    "stella": {"lemma": "stella", "stem": "stell", "declension": "1", "translation": "звезда", "pronunciation": "стэ́лла"},
    "gloria": {"lemma": "gloria", "stem": "glori", "declension": "1", "translation": "слава", "pronunciation": "гло́риа"},
    "mundus": {"lemma": "mundus", "stem": "mund", "declension": "2", "translation": "мир", "pronunciation": "му́ндус"},
    "venio": {"lemma": "venio", "stem": "ven", "declension": "irr", "translation": "приходить", "pronunciation": "вэ́нио"},
    "video": {"lemma": "video", "stem": "vid", "declension": "irr", "translation": "видеть", "pronunciation": "ви́дэо"},
    "vinco": {"lemma": "vinco", "stem": "vic", "declension": "irr", "translation": "побеждать", "pronunciation": "ви́нко"},
    "carpo": {"lemma": "carpo", "stem": "carp", "declension": "irr", "translation": "ловить", "pronunciation": "ка́рпо"},
    "cogito": {"lemma": "cogito", "stem": "cogit", "declension": "irr", "translation": "мыслить", "pronunciation": "ко́гито"},
    "sum": {"lemma": "sum", "stem": "es", "declension": "irr", "translation": "быть", "pronunciation": "сум"},
    "memini": {"lemma": "memini", "stem": "memin", "declension": "irr", "translation": "помнить", "pronunciation": "мэ́мини"},
    "divido": {"lemma": "divido", "stem": "divid", "declension": "irr", "translation": "разделять", "pronunciation": "ди́видо"},
    "impero": {"lemma": "impero", "stem": "imper", "declension": "irr", "translation": "властвовать", "pronunciation": "и́мпэро"},
    "transeo": {"lemma": "transeo", "stem": "trans", "declension": "irr", "translation": "проходить", "pronunciation": "тра́нсэо"},
    "ergo": {"lemma": "ergo", "stem": "erg", "declension": "irr", "translation": "следовательно", "pronunciation": "э́рго"},
    "veni": {"lemma": "veni", "stem": "ven", "declension": "irr", "translation": "пришёл", "pronunciation": "вэ́ни"},
    "vidi": {"lemma": "vidi", "stem": "vid", "declension": "irr", "translation": "увидел", "pronunciation": "ви́ди"},
    "vici": {"lemma": "vici", "stem": "vic", "declension": "irr", "translation": "победил", "pronunciation": "ви́ки"},
    "est": {"lemma": "est", "stem": "es", "declension": "irr", "translation": "есть", "pronunciation": "эст"},
    "carpe": {"lemma": "carpe", "stem": "carp", "declension": "irr", "translation": "лови", "pronunciation": "ка́рпэ"},
    "diem": {"lemma": "diem", "stem": "di", "declension": "5", "translation": "день (вин.п.)", "pronunciation": "ди́эм"},
    "memento": {"lemma": "memento", "stem": "mement", "declension": "irr", "translation": "помни", "pronunciation": "мэмэ́нто"},
    "mori": {"lemma": "mori", "stem": "mor", "declension": "irr", "translation": "смерти", "pronunciation": "мо́ри"},
    "populi": {"lemma": "populi", "stem": "popul", "declension": "2", "translation": "народа", "pronunciation": "по́пули"},
    "dei": {"lemma": "dei", "stem": "de", "declension": "2", "translation": "бога", "pronunciation": "дэ́и"},
    "astra": {"lemma": "astra", "stem": "astr", "declension": "1", "translation": "звёзды", "pronunciation": "а́стра"},
    "divide": {"lemma": "divide", "stem": "divid", "declension": "irr", "translation": "разделяй", "pronunciation": "ди́видэ"},
    "impera": {"lemma": "impera", "stem": "imper", "declension": "irr", "translation": "властвуй", "pronunciation": "и́мпэра"},
    "transit": {"lemma": "transit", "stem": "trans", "declension": "irr", "translation": "проходит", "pronunciation": "тра́нсит"},
    "mundi": {"lemma": "mundi", "stem": "mund", "declension": "2", "translation": "мира", "pronunciation": "му́нди"}
  }
}
EOF
    echo "✅ Начальный файл создан."
else
    echo "✅ Файл данных уже существует: $DATA_HOME/$DATA_FILE"
fi

# Копируем файл во временную папку для работы сервера
cp "$DATA_HOME/$DATA_FILE" "$TMP_DATA"
echo "📋 Временная копия: $TMP_DATA"

# ---------- Функция генерации HTML (содержит всю клиентскую логику) ----------
generate_html() {
    cat > /tmp/research_page.html <<'HTML_EOF'
<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Латинский тренажёр — крылатые фразы</title>
    <style>
        /* Тёмная уютная тема */
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body {
            font-family: 'Segoe UI', Roboto, Arial, sans-serif;
            background: #121212;
            color: #e0e0e0;
            padding: 1rem;
            line-height: 1.5;
        }
        .container {
            max-width: 1400px;
            margin: 0 auto;
        }
        h1, h2, h3 {
            font-weight: 400;
            color: #bbbbbb;
            border-bottom: 1px solid #333;
            padding-bottom: 0.5rem;
            margin-bottom: 1.5rem;
        }
        .section {
            background: #1e1e1e;
            border-radius: 16px;
            padding: 1.8rem;
            margin-bottom: 2rem;
            box-shadow: 0 8px 24px rgba(0,0,0,0.5);
            border: 1px solid #333;
        }
        input, select, button, textarea {
            padding: 0.7rem 1.2rem;
            font-size: 1rem;
            border-radius: 40px;
            border: none;
            outline: none;
            background: #2d2d2d;
            color: #e0e0e0;
            border: 1px solid #444;
            transition: all 0.2s;
            margin: 0.5rem 0.5rem 0.5rem 0;
        }
        textarea {
            border-radius: 20px;
            resize: vertical;
            font-family: inherit;
        }
        input:focus, select:focus, textarea:focus {
            border-color: #81c784;
            background: #383838;
        }
        button {
            background: #2e7d32;
            color: white;
            font-weight: 500;
            cursor: pointer;
            border: none;
            box-shadow: 0 4px 8px rgba(0,0,0,0.3);
        }
        button:hover {
            background: #1b5e20;
            transform: translateY(-2px);
        }
        .danger-btn {
            background: #b71c1c;
        }
        .danger-btn:hover {
            background: #8e0000;
        }
        table {
            border-collapse: collapse;
            width: 100%;
            margin: 1.5rem 0;
            background: #252525;
            border-radius: 12px;
            overflow: hidden;
            box-shadow: 0 4px 12px rgba(0,0,0,0.4);
        }
        th {
            background: #1e3a2a;
            color: #c8e6c9;
            font-weight: 500;
            padding: 12px;
        }
        td {
            border: 1px solid #3a3a3a;
            padding: 10px;
            color: #d0d0d0;
        }
        .word-card {
            background: #252525;
            border-radius: 16px;
            padding: 1.8rem;
            margin: 1.5rem 0;
            border-left: 6px solid #558b2f;
            position: relative;
        }
        .deleteBtn {
            position: absolute;
            top: 1rem;
            right: 1rem;
            background: #b71c1c;
            border-radius: 24px;
            padding: 0.5rem 1.2rem;
            font-size: 0.9rem;
        }
        .badge {
            background: #2e7d32;
            color: #e8f5e9;
            padding: 4px 12px;
            border-radius: 40px;
            font-size: 0.8rem;
            margin-left: 0.8rem;
            cursor: help;
        }
        .tooltip {
            position: absolute;
            z-index: 9999;
            pointer-events: none;
            background: #424242;
            color: #f5f5f5;
            padding: 8px 14px;
            border-radius: 20px;
            font-size: 0.9rem;
            max-width: 300px;
            white-space: pre-line;
            box-shadow: 0 8px 16px rgba(0,0,0,0.6);
            border: 1px solid #555;
            opacity: 0;
            visibility: hidden;
            transition: opacity 0.2s;
        }
        .tooltip::after {
            content: '';
            position: absolute;
            width: 0;
            height: 0;
            border: 8px solid transparent;
        }
        .tooltip.top::after {
            bottom: 100%;
            left: 50%;
            transform: translateX(-50%);
            border-bottom-color: #424242;
        }
        .tooltip.bottom::after {
            top: 100%;
            left: 50%;
            transform: translateX(-50%);
            border-top-color: #424242;
        }
        .score-board {
            background: #263238;
            padding: 1.2rem;
            border-radius: 48px;
            display: flex;
            align-items: center;
            justify-content: space-around;
            font-size: 1.2rem;
            color: #b0bec5;
            margin: 1.5rem 0;
            border: 1px solid #37474f;
            flex-wrap: wrap;
            gap: 0.5rem;
        }
        .score-board strong {
            color: #ffb74d;
        }
        .word-selector {
            display: flex;
            gap: 1rem;
            align-items: center;
            flex-wrap: wrap;
            margin-bottom: 1.5rem;
        }
        .word-selector select {
            flex: 2;
            min-width: 300px;
        }
        .info-message {
            color: #81c784;
            margin-top: 0.5rem;
            font-style: italic;
        }
        .search-message {
            color: #ffb74d;
            margin-left: 1rem;
        }
        .warning {
            color: #ff8a80;
            font-weight: 500;
        }
        #emptyInputWarning {
            color: #ff8a80;
            font-weight: bold;
            margin-top: 0.5rem;
        }
        #currentTestWordInfo {
            background: #1e2a2a;
            padding: 1rem 1.5rem;
            border-radius: 40px;
            border-left: 6px solid #558b2f;
            margin: 1.5rem 0;
        }
        hr {
            border: 0.5px solid #333;
            margin: 2rem 0;
        }
        .phrase-selector {
            display: flex;
            gap: 1rem;
            margin-bottom: 1rem;
            align-items: center;
            flex-wrap: wrap;
        }
        .phrase-selector select {
            flex: 3;
            min-width: 300px;
        }
        /* Адаптивность */
        @media (max-width: 768px) {
            body { padding: 0.5rem; }
            .section { padding: 1rem; }
            .word-selector { flex-direction: column; align-items: stretch; }
            .word-selector select { min-width: auto; }
            .phrase-selector { flex-direction: column; align-items: stretch; }
            .phrase-selector select { min-width: auto; }
            .score-board { flex-direction: column; text-align: center; }
            table { font-size: 0.9rem; }
            th, td { padding: 6px; }
            .deleteBtn { position: static; margin-bottom: 1rem; display: inline-block; }
        }
        #testContent {
            margin-top: 1.5rem;
        }
        #testContent input, #testContent button {
            margin-right: 0.5rem;
            margin-bottom: 0.5rem;
        }
        .result {
            margin-top: 1rem;
        }

        /* Стили для выпадающих подсказок */
        .suggestions-container {
            position: relative;
            width: 100%;
        }
        .suggestions-list {
            position: absolute;
            top: 100%;
            left: 0;
            right: 0;
            background: #2d2d2d;
            border: 1px solid #444;
            border-radius: 10px;
            max-height: 200px;
            overflow-y: auto;
            z-index: 1000;
            display: none;
            margin-top: 2px;
            box-shadow: 0 8px 16px rgba(0,0,0,0.5);
        }
        .suggestions-list.active {
            display: block;
        }
        .suggestion-item {
            padding: 0.7rem 1rem;
            cursor: pointer;
            color: #e0e0e0;
            border-bottom: 1px solid #3a3a3a;
            transition: background 0.2s;
        }
        .suggestion-item:last-child {
            border-bottom: none;
        }
        .suggestion-item:hover,
        .suggestion-item.selected {
            background: #3a3a3a;
        }
        .suggestion-item small {
            color: #aaa;
            font-size: 0.8rem;
            margin-left: 0.5rem;
        }

        /* ========== КНОПКА-ПАУЧОК ========== */
        #spiderButton {
            position: fixed;
            bottom: 30px;
            right: 30px;
            width: 70px;
            height: 70px;
            border-radius: 50%;
            background: rgba(46, 125, 50, 0.2);
            border: 2px solid #4caf50;
            box-shadow: 0 0 15px rgba(76, 175, 80, 0.5);
            cursor: pointer;
            display: flex;
            align-items: center;
            justify-content: center;
            z-index: 9998;
            opacity: 0;
            visibility: hidden;
            transition: opacity 0.5s ease, visibility 0.5s ease, transform 0.3s ease;
            backdrop-filter: blur(5px);
            overflow: hidden;
        }
        #spiderButton.visible {
            opacity: 1;
            visibility: visible;
        }
        #spiderButton:hover {
            transform: scale(1.1);
            background: rgba(46, 125, 50, 0.3);
            box-shadow: 0 0 25px rgba(76, 175, 80, 0.8);
        }
        #spiderButton:active {
            transform: scale(0.95);
        }

        /* Паучок (SVG внутри кнопки) */
        .spider-icon {
            width: 50px;
            height: 50px;
            fill: none;
            stroke: #81c784;
            stroke-width: 2;
            stroke-linecap: round;
            stroke-linejoin: round;
            filter: drop-shadow(0 0 5px #4caf50);
            transition: all 0.3s ease;
        }
        #spiderButton:hover .spider-icon {
            stroke: #a5d6a7;
            filter: drop-shadow(0 0 8px #81c784);
            transform: rotate(5deg);
        }

        /* Паутинка (декоративные линии) */
        .web-lines {
            position: absolute;
            top: -10px;
            left: -10px;
            right: -10px;
            bottom: -10px;
            pointer-events: none;
            opacity: 0.3;
            transition: opacity 0.3s ease;
        }
        #spiderButton:hover .web-lines {
            opacity: 0.6;
        }
        .web-lines::before,
        .web-lines::after {
            content: '';
            position: absolute;
            background: transparent;
            border: 1px dashed #81c784;
            border-radius: 50%;
            width: 80px;
            height: 80px;
            top: -5px;
            left: -5px;
            animation: rotate 10s linear infinite;
        }
        .web-lines::after {
            width: 90px;
            height: 90px;
            top: -10px;
            left: -10px;
            animation-duration: 8s;
            animation-direction: reverse;
        }
        @keyframes rotate {
            from { transform: rotate(0deg); }
            to { transform: rotate(360deg); }
        }
    </style>
</head>
<body>
<div class="container">
    <h1>🍂 Латынь сквозь века — крылатые фразы</h1>

    <div id="smart-tooltip" class="tooltip"></div>

    <!-- Кнопка-паучок для прокрутки вверх -->
    <div id="spiderButton" onclick="window.scrollTo({top: 0, behavior: 'smooth'});">
        <div class="web-lines"></div>
        <svg class="spider-icon" viewBox="0 0 100 100">
            <!-- Тело паука -->
            <circle cx="50" cy="50" r="20" fill="none" stroke="currentColor" stroke-width="3"/>
            <!-- Глаза -->
            <circle cx="40" cy="45" r="3" fill="#81c784"/>
            <circle cx="60" cy="45" r="3" fill="#81c784"/>
            <!-- Лапки (слева) -->
            <line x1="30" y1="40" x2="15" y2="30" stroke="currentColor" stroke-width="2"/>
            <line x1="30" y1="50" x2="10" y2="50" stroke="currentColor" stroke-width="2"/>
            <line x1="30" y1="60" x2="15" y2="70" stroke="currentColor" stroke-width="2"/>
            <!-- Лапки (справа) -->
            <line x1="70" y1="40" x2="85" y2="30" stroke="currentColor" stroke-width="2"/>
            <line x1="70" y1="50" x2="90" y2="50" stroke="currentColor" stroke-width="2"/>
            <line x1="70" y1="60" x2="85" y2="70" stroke="currentColor" stroke-width="2"/>
        </svg>
    </div>

    <!-- Блок выбора существующей фразы -->
    <div class="section">
        <h2>📜 Избранные фразы</h2>
        <div class="phrase-selector">
            <select id="phraseSelect" data-tooltip="Выберите сохранённую фразу. После нажатия кнопки она будет разобрана на слова.">
                <option value="">— выберите фразу —</option>
            </select>
            <button id="loadPhraseBtn" data-tooltip="Разобрать выбранную фразу и добавить новые слова в список.">Загрузить слова фразы</button>
        </div>
        <div id="phraseMessage" class="info-message"></div>
    </div>

    <!-- Блок добавления новой фразы с переводом -->
    <div class="section">
        <h2>➕ Добавить новую фразу</h2>
        <div style="display: flex; flex-wrap: wrap; gap: 1rem; align-items: center;">
            <input type="text" id="newPhraseInput" placeholder="Введите фразу, например: 'Alea iacta est'" size="40" data-tooltip="Введите латинскую фразу." />
            <input type="text" id="newPhraseTranslationInput" placeholder="Перевод фразы, например: 'жребий брошен'" size="40" data-tooltip="Введите перевод фразы на русский." />
            <button id="addPhraseBtn" data-tooltip="Сохранить фразу с переводом в хранилище и сразу добавить её слова в список.">Сохранить и добавить слова</button>
        </div>
        <div id="newPhraseMessage" class="info-message"></div>
    </div>

    <!-- Поиск и добавление слова (по-русски или по-латински) с подсказками -->
    <div class="section">
        <h2>🔍 Найти слово и добавить</h2>
        <div class="suggestions-container">
            <input type="text" id="wordInput" placeholder="Введите слово по-русски или по-латински (например, 'девочка' или 'puella')" size="40" data-tooltip="Введите русский перевод или латинское слово. По мере ввода появляются подсказки." autocomplete="off" />
            <div id="suggestionsList" class="suggestions-list"></div>
        </div>
        <button id="addWordBtn" data-tooltip="Найти слово в словаре и добавить его в список для изучения.">Добавить слово</button>
        <span id="wordMessage" class="search-message"></span>
    </div>

    <!-- Мои слова -->
    <div class="section">
        <h2>📚 Мои слова <span class="badge" id="wordCount">0</span></h2>
        <div id="wordsContainer"></div>
    </div>

    <!-- Тестирование с баллами -->
    <div class="section" id="testArea">
        <h2>🧪 Тренировка</h2>
        <div class="word-selector">
            <label for="testWordSelect">Выберите слово для теста:</label>
            <select id="testWordSelect" data-tooltip="Выберите слово из вашего списка для тренировки."></select>
            <button id="startTestBtn" data-tooltip="Начать тест с выбранным словом (баллы обнуляются).">Начать с этим словом</button>
            <button id="randomTestBtn" class="danger-btn" data-tooltip="Выбрать случайное слово из списка и начать тест.">Случайное слово</button>
        </div>
        <div class="score-board">
            <span>🔰 Баллы: <strong id="scoreDisplay">0</strong></span>
            <span>🎯 Цель: <strong>50</strong></span>
            <span>⚡ <span id="progressDisplay">0/50</span></span>
        </div>
        <div id="currentTestWordInfo">
            <span id="currentTestWordText">(слово не выбрано)</span>
        </div>
        <div id="testContent" style="display: none;">
            <p><strong id="testQuestion"></strong></p>
            <input type="text" id="testAnswer" placeholder="Ваш ответ" data-tooltip="Введите форму слова в нужном падеже и числе." />
            <button id="checkTestBtn" data-tooltip="Проверить ответ (+10 за правильный, -5 за ошибку).">Проверить</button>
            <div id="testResult" class="result"></div>
            <div id="emptyInputWarning" class="warning" style="display: none;">⚠️ Поле не может быть пустым</div>
        </div>
    </div>

    <hr />
    <p style="text-align: center; color: #777;">разбор крылатых выражений — погружение в античность</p>
</div>

<script>
    // =========================================================================
    // КЛИЕНТСКАЯ ЧАСТЬ (JavaScript)
    // =========================================================================

    // ---------- Глобальные переменные ----------
    let dictionary = {};
    let phrases = [];               // массив объектов {text, translation}
    let myWords = JSON.parse(localStorage.getItem('latinWords')) || [];

    // ---------- Шаблоны окончаний (без изменений) ----------
    const endingsTemplates = {
        "1": { 
            sg: { nom: "a", gen: "ae", dat: "ae", acc: "am", abl: "ā", voc: "a" },
            pl: { nom: "ae", gen: "ārum", dat: "īs", acc: "ās", abl: "īs", voc: "ae" },
            pron: { sg: { nom: "а", gen: "э", dat: "э", acc: "ам", abl: "а", voc: "а" },
                    pl: { nom: "э", gen: "арум", dat: "ис", acc: "ас", abl: "ис", voc: "э" } }
        },
        "2": { 
            sg: { nom: "us", gen: "i", dat: "o", acc: "um", abl: "o", voc: "e" },
            pl: { nom: "i", gen: "orum", dat: "is", acc: "os", abl: "is", voc: "i" },
            pron: { sg: { nom: "ус", gen: "и", dat: "о", acc: "ум", abl: "о", voc: "э" },
                    pl: { nom: "и", gen: "орум", dat: "ис", acc: "ос", abl: "ис", voc: "и" } }
        },
        "2n":{ 
            sg: { nom: "um", gen: "i", dat: "o", acc: "um", abl: "o", voc: "um" },
            pl: { nom: "a", gen: "orum", dat: "is", acc: "a", abl: "is", voc: "a" },
            pron: { sg: { nom: "ум", gen: "и", dat: "о", acc: "ум", abl: "о", voc: "ум" },
                    pl: { nom: "а", gen: "орум", dat: "ис", acc: "а", abl: "ис", voc: "а" } }
        },
        "3": { 
            sg: { nom: "", gen: "is", dat: "i", acc: "em", abl: "e", voc: "" },
            pl: { nom: "es", gen: "um", dat: "ibus", acc: "es", abl: "ibus", voc: "es" },
            pron: { sg: { nom: "", gen: "ис", dat: "и", acc: "эм", abl: "э", voc: "" },
                    pl: { nom: "эс", gen: "ум", dat: "ибус", acc: "эс", abl: "ибус", voc: "эс" } }
        },
        "4": { 
            sg: { nom: "us", gen: "us", dat: "ui", acc: "um", abl: "u", voc: "us" },
            pl: { nom: "us", gen: "uum", dat: "ibus", acc: "us", abl: "ibus", voc: "us" },
            pron: { sg: { nom: "ус", gen: "ус", dat: "уи", acc: "ум", abl: "у", voc: "ус" },
                    pl: { nom: "ус", gen: "уум", dat: "ибус", acc: "ус", abl: "ибус", voc: "ус" } }
        },
        "5": { 
            sg: { nom: "es", gen: "ei", dat: "ei", acc: "em", abl: "e", voc: "es" },
            pl: { nom: "es", gen: "erum", dat: "ebus", acc: "es", abl: "ebus", voc: "es" },
            pron: { sg: { nom: "эс", gen: "эй", dat: "эй", acc: "эм", abl: "э", voc: "эс" },
                    pl: { nom: "эс", gen: "эрум", dat: "эбус", acc: "эс", abl: "эбус", voc: "эс" } }
        },
        "irr": {
            sg: { nom: "", gen: "", dat: "", acc: "", abl: "", voc: "" },
            pl: { nom: "", gen: "", dat: "", acc: "", abl: "", voc: "" },
            pron: { sg: {}, pl: {} }
        }
    };

    const declensionDescriptions = {
        "1": "Первое склонение: женский род, окончания -a, -ae, -ae, -am, -ā, -a.",
        "2": "Второе склонение: мужской род на -us, средний на -um.",
        "2n": "Второе склонение средний род: -um, -i, -o, -um, -o, -um.",
        "3": "Третье склонение: все роды, родительный падеж -is.",
        "4": "Четвёртое склонение: мужской на -us, средний на -u.",
        "5": "Пятое склонение: женский род на -es.",
        "irr": "Неправильное слово (глагол, наречие). Таблица не применяется."
    };

    // ---------- Загрузка данных с сервера ----------
    async function loadServerData() {
        try {
            const response = await fetch('/data.json');
            if (response.ok) {
                const data = await response.json();
                dictionary = data.dictionary || {};
                // Преобразуем phrases, если они пришли как массив строк (старая версия)
                if (Array.isArray(data.phrases)) {
                    if (data.phrases.length > 0 && typeof data.phrases[0] === 'string') {
                        // Старый формат: массив строк. Преобразуем в объекты с пустым переводом
                        phrases = data.phrases.map(text => ({ text, translation: '' }));
                        // Сразу сохраним обратно на сервер, чтобы обновить структуру
                        await saveServerData();
                    } else {
                        // Уже объекты
                        phrases = data.phrases;
                    }
                } else {
                    phrases = [];
                }
                updatePhraseSelect();
                rebuildSuggestions();  // перестроить подсказки после загрузки словаря
                console.log('Данные загружены с сервера');
            } else {
                console.error('Не удалось загрузить данные с сервера');
            }
        } catch (e) {
            console.error('Ошибка загрузки данных:', e);
        }
    }

    // ---------- Сохранение данных на сервер ----------
    async function saveServerData() {
        const dataToSave = { dictionary: dictionary, phrases: phrases };
        try {
            const response = await fetch('/save_data', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(dataToSave)
            });
            if (response.ok) {
                console.log('Данные сохранены на сервере');
            } else {
                console.error('Ошибка сохранения данных');
            }
        } catch (e) {
            console.error('Ошибка при отправке данных:', e);
        }
    }

    // ---------- Обновление выпадающего списка фраз (с переводом) ----------
    function updatePhraseSelect() {
        const select = document.getElementById('phraseSelect');
        select.innerHTML = '<option value="">— выберите фразу —</option>';
        phrases.forEach(p => {
            const option = document.createElement('option');
            option.value = p.text;                // храним латинский текст как value
            option.textContent = `${p.text} — ${p.translation || '?'}`;
            select.appendChild(option);
        });
    }

    // ---------- Добавление новой фразы (регистронезависимая проверка) ----------
    async function addNewPhrase(phraseText, phraseTranslation) {
        const lowerPhrase = phraseText.toLowerCase();
        // Проверяем, есть ли уже такая фраза (по тексту, без учёта регистра)
        if (phrases.some(p => p.text.toLowerCase() === lowerPhrase)) {
            showTemporaryMessage(document.getElementById('newPhraseMessage'), '⚠️ Такая фраза уже существует', false);
            return;
        }
        // Добавляем объект
        phrases.push({ text: phraseText, translation: phraseTranslation });
        // Разбираем фразу на слова и добавляем их в словарь (упрощённо)
        const words = phraseText.split(/[\s,]+/).filter(w => w.length > 0);
        let addedCount = 0;
        words.forEach(word => {
            const cleanWord = word.replace(/[.!?;:]$/, '').toLowerCase();
            if (!dictionary[cleanWord]) {
                dictionary[cleanWord] = {
                    lemma: cleanWord,
                    stem: cleanWord,
                    declension: "irr",
                    translation: cleanWord,
                    pronunciation: "?"
                };
                addedCount++;
            }
        });
        rebuildSuggestions(); // обновить подсказки после изменения словаря
        await saveServerData();
        updatePhraseSelect();
        showTemporaryMessage(document.getElementById('newPhraseMessage'), `✅ Фраза добавлена. Добавлено ${addedCount} новых слов в словарь.`, true);
        loadPhrase(phraseText); // сразу добавляем слова в список изучения
    }

    // ---------- Загрузка фразы (разбор и добавление слов в myWords) ----------
    function loadPhrase(phraseText) {
        const words = phraseText.split(/[\s,]+/).filter(w => w.length > 0);
        const phraseMessage = document.getElementById('phraseMessage');
        let addedCount = 0;
        let notFound = [];

        words.forEach(word => {
            const cleanWord = word.replace(/[.!?;:]$/, '').toLowerCase();
            const entry = dictionary[cleanWord];
            if (entry && !myWords.some(w => w.lemma === entry.lemma)) {
                const newId = myWords.length > 0 ? Math.max(...myWords.map(w => w.id)) + 1 : 1;
                myWords.push({
                    id: newId,
                    lemma: entry.lemma,
                    stem: entry.stem || cleanWord,
                    translation: entry.translation || cleanWord,
                    declension: entry.declension || "irr",
                    pronunciation: entry.pronunciation || "?"
                });
                addedCount++;
            } else if (!entry) {
                notFound.push(cleanWord);
            } else {
                // слово уже есть в myWords, пропускаем
            }
        });

        let msg = '';
        if (addedCount > 0) {
            saveWords();
            refreshWordsList();
            msg += `✅ Добавлено ${addedCount} новых слов. `;
        }
        if (notFound.length > 0) {
            msg += `⚠️ Не найдены в словаре: ${notFound.join(', ')}.`;
        }
        showTemporaryMessage(phraseMessage, msg, addedCount > 0);
    }

    // ---------- Добавление слова по вводу (русскому или латинскому) ----------
    async function addWordFromInput(inputText) {
        const cleanInput = inputText.trim().toLowerCase();
        if (!cleanInput) {
            showTemporaryMessage(document.getElementById('wordMessage'), 'Введите слово', false);
            return;
        }

        // Сначала ищем как русский ключ
        let entry = dictionary[cleanInput];
        let foundBy = 'ru';

        if (!entry) {
            // Если не нашли как русский, строим обратный индекс и ищем как латинскую лемму
            const latToRus = {};
            for (let [rus, data] of Object.entries(dictionary)) {
                latToRus[data.lemma] = rus;
            }
            const rusKey = latToRus[cleanInput];
            if (rusKey) {
                entry = dictionary[rusKey];
                foundBy = 'lat';
            }
        }

        if (!entry) {
            showTemporaryMessage(document.getElementById('wordMessage'), 'Слово не найдено в словаре', false);
            return;
        }

        // Проверяем, есть ли уже слово с такой леммой в myWords
        if (myWords.some(w => w.lemma === entry.lemma)) {
            showTemporaryMessage(document.getElementById('wordMessage'), 'Это слово уже добавлено', false);
            return;
        }

        const newId = myWords.length > 0 ? Math.max(...myWords.map(w => w.id)) + 1 : 1;
        myWords.push({
            id: newId,
            lemma: entry.lemma,
            stem: entry.stem,
            translation: entry.translation || entry.lemma,
            declension: entry.declension || "irr",
            pronunciation: entry.pronunciation || "?"
        });
        saveWords();
        refreshWordsList();
        document.getElementById('wordInput').value = '';
        hideSuggestions();
        showTemporaryMessage(document.getElementById('wordMessage'), `✅ Слово "${entry.lemma}" добавлено`, true);
    }

    // ---------- Работа с myWords ----------
    function saveWords() {
        localStorage.setItem('latinWords', JSON.stringify(myWords));
        document.getElementById('wordCount').textContent = myWords.length;
        updateWordSelector();
    }

    function refreshWordsList() {
        const container = document.getElementById('wordsContainer');
        if (myWords.length === 0) {
            container.innerHTML = '<p>Список пуст. Выберите фразу или добавьте слово.</p>';
        } else {
            let html = '';
            // Сортируем по id (новые сверху)
            [...myWords].sort((a,b) => b.id - a.id).forEach(w => html += renderWordCard(w));
            container.innerHTML = html;
        }
        document.getElementById('wordCount').textContent = myWords.length;
    }

    function updateWordSelector() {
        const select = document.getElementById('testWordSelect');
        select.innerHTML = '';
        if (myWords.length === 0) {
            select.innerHTML = '<option value="">— нет слов —</option>';
            return;
        }
        myWords.forEach(w => {
            const opt = document.createElement('option');
            opt.value = w.id;
            opt.textContent = `${w.lemma} — ${w.translation}`;
            select.appendChild(opt);
        });
    }

    // ---------- Функция отрисовки карточки слова ----------
    function renderWordCard(word) {
        const cases = ["nom", "gen", "dat", "acc", "abl", "voc"];
        const numbers = ["sg", "pl"];
        const caseNames = { nom:'Nom', gen:'Gen', dat:'Dat', acc:'Acc', abl:'Abl', voc:'Voc' };
        const caseTooltips = {
            nom: 'Именительный падеж (кто? что?)',
            gen: 'Родительный падеж (кого? чего?)',
            dat: 'Дательный падеж (кому? чему?)',
            acc: 'Винительный падеж (кого? что?)',
            abl: 'Творительный/отложительный падеж (кем? чем? о ком? о чём?)',
            voc: 'Звательный падеж (обращение)'
        };

        let html = `<div class="word-card" data-word-id="${word.id}">`;
        html += `<button class="deleteBtn" data-id="${word.id}" data-tooltip="Удалить это слово из списка. Прогресс по нему будет потерян.">✖ Удалить</button>`;
        html += `<h3>${word.lemma} — ${word.translation} <span class="badge" data-tooltip="${declensionDescriptions[word.declension] || 'Склонение'}">${word.declension} скл.</span></h3>`;
        html += '<table><thead><tr>';
        html += `<th data-tooltip="Единственное / множественное число">Число</th>`;
        cases.forEach(c => {
            html += `<th data-tooltip="${caseTooltips[c]}">${caseNames[c]}</th>`;
        });
        html += '</tr></thead><tbody>';

        numbers.forEach(num => {
            html += '<tr>';
            html += `<td data-tooltip="${num === 'sg' ? 'Единственное число' : 'Множественное число'}">${num === 'sg' ? 'Ед.ч.' : 'Мн.ч.'}</td>`;
            cases.forEach(c => {
                const { form, pron } = getWordFormAndPron(word, c, num);
                html += `<td data-tooltip="${word.translation} (${c}, ${num})\nФорма: ${form}\nПроизношение: ${pron}">${form}</td>`;
            });
            html += '</tr>';
        });
        html += '</tbody></table>';
        html += '</div>';
        return html;
    }

    // ---------- Функция получения формы и произношения ----------
    function getWordFormAndPron(word, caseCode, number) {
        const decl = word.declension;
        const template = endingsTemplates[decl];
        if (!template) return { form: '?', pron: '?' };
        const endingObj = template[number];
        if (!endingObj) return { form: '?', pron: '?' };
        let ending = endingObj[caseCode];
        if (ending === undefined) return { form: '?', pron: '?' };

        // Особые случаи для известных лемм
        if (word.lemma === 'rex' && caseCode === 'nom' && number === 'sg') return { form: 'rex', pron: 'рэкс' };
        if (word.lemma === 'rex' && caseCode === 'voc' && number === 'sg') return { form: 'rex', pron: 'рэкс' };
        if (word.lemma === 'lex' && caseCode === 'nom' && number === 'sg') return { form: 'lex', pron: 'лэкс' };
        if (word.lemma === 'lex' && caseCode === 'voc' && number === 'sg') return { form: 'lex', pron: 'лэкс' };
        if (word.lemma === 'ager' && caseCode === 'nom' && number === 'sg') return { form: 'ager', pron: 'а́гэр' };
        if (word.lemma === 'ager' && caseCode === 'voc' && number === 'sg') return { form: 'ager', pron: 'а́гэр' };
        if (word.lemma === 'homo' && caseCode === 'nom' && number === 'sg') return { form: 'homo', pron: 'хо́мо' };
        if (word.lemma === 'homo' && caseCode === 'voc' && number === 'sg') return { form: 'homo', pron: 'хо́мо' };
        if (word.lemma === 'tempus' && caseCode === 'nom' && number === 'sg') return { form: 'tempus', pron: 'тэ́мпус' };
        if (word.lemma === 'tempus' && caseCode === 'voc' && number === 'sg') return { form: 'tempus', pron: 'тэ́мпус' };
        if (decl === '3' && caseCode === 'nom' && number === 'sg') return { form: word.lemma, pron: word.pronunciation || '?' };
        if (decl === '3' && caseCode === 'voc' && number === 'sg') return { form: word.lemma, pron: word.pronunciation || '?' };
        if (decl === 'irr') return { form: word.lemma, pron: word.pronunciation || '?' };

        const form = word.stem + ending;
        let basePron = word.pronunciation || '';
        let pronEnding = '';
        if (template.pron && template.pron[number] && template.pron[number][caseCode]) {
            pronEnding = template.pron[number][caseCode];
        }
        const pron = basePron + pronEnding;
        return { form, pron };
    }

    // ---------- Функция для показа временных сообщений ----------
    function showTemporaryMessage(element, text, isSuccess = true) {
        element.innerHTML = text;
        element.style.opacity = '1';
        setTimeout(() => {
            element.style.opacity = '0';
            setTimeout(() => element.innerHTML = '', 500);
        }, 4000);
    }

    // ---------- Тестирование ----------
    let currentTestWord = null;
    let testCase = null;
    let testNumber = null;
    let currentScore = 0;
    const TARGET_SCORE = 50;
    const CORRECT_BONUS = 10;
    const WRONG_PENALTY = -5;

    function startTestWithWord(word) {
        if (!word) return;
        currentTestWord = word;
        currentScore = 0;
        updateScoreDisplay();

        document.getElementById('currentTestWordText').innerHTML =
            `Текущее слово: <strong>${word.lemma}</strong> — ${word.translation} (${word.declension} скл.)`;

        const casesList = ["nom", "gen", "dat", "acc", "abl", "voc"];
        const numbersList = ["sg", "pl"];
        testCase = casesList[Math.floor(Math.random() * casesList.length)];
        testNumber = numbersList[Math.floor(Math.random() * numbersList.length)];

        const caseNames = { nom:'именительный', gen:'родительный', dat:'дательный', acc:'винительный', abl:'творительный/отложительный', voc:'звательный' };
        const numNames = { sg:'единственное', pl:'множественное' };

        document.getElementById('testQuestion').textContent =
            `Слово: "${word.translation}" (${word.lemma}). Напишите форму ${caseNames[testCase]} падежа, ${numNames[testNumber]} число.`;
        document.getElementById('testContent').style.display = 'block';
        document.getElementById('testAnswer').value = '';
        document.getElementById('testResult').innerHTML = '';
        document.getElementById('emptyInputWarning').style.display = 'none';
    }

    function updateScoreDisplay() {
        document.getElementById('scoreDisplay').textContent = currentScore;
        document.getElementById('progressDisplay').textContent = `${currentScore}/${TARGET_SCORE}`;
    }

    function checkAnswer() {
        const answerInput = document.getElementById('testAnswer');
        const answer = answerInput.value.trim();
        const warningDiv = document.getElementById('emptyInputWarning');

        if (answer === '') {
            warningDiv.style.display = 'block';
            setTimeout(() => warningDiv.style.display = 'none', 4000);
            return;
        } else {
            warningDiv.style.display = 'none';
        }

        if (!currentTestWord) return;

        const { form: correct, pron } = getWordFormAndPron(currentTestWord, testCase, testNumber);
        const resultDiv = document.getElementById('testResult');

        if (answer.toLowerCase() === correct.toLowerCase()) {
            currentScore += CORRECT_BONUS;
            showTemporaryMessage(resultDiv, `<span class="correct" style="color:#81c784;">✓ Правильно! +10 баллов</span>`, true);

            if (currentScore >= TARGET_SCORE) {
                const index = myWords.findIndex(w => w.id === currentTestWord.id);
                if (index !== -1) {
                    myWords.splice(index, 1);
                    saveWords();
                    refreshWordsList();
                }

                if (myWords.length > 0) {
                    const randomIndex = Math.floor(Math.random() * myWords.length);
                    startTestWithWord(myWords[randomIndex]);
                } else {
                    currentTestWord = null;
                    document.getElementById('testContent').style.display = 'none';
                    document.getElementById('currentTestWordText').innerHTML = 'Слов больше нет. Выберите фразу.';
                    resultDiv.innerHTML = '';
                }
            } else {
                const casesList = ["nom","gen","dat","acc","abl","voc"];
                const numbersList = ["sg","pl"];
                testCase = casesList[Math.floor(Math.random() * casesList.length)];
                testNumber = numbersList[Math.floor(Math.random() * numbersList.length)];
                const caseNames = { nom:'именительный', gen:'родительный', dat:'дательный', acc:'винительный', abl:'творительный/отложительный', voc:'звательный' };
                const numNames = { sg:'единственное', pl:'множественное' };
                document.getElementById('testQuestion').textContent =
                    `Слово: "${currentTestWord.translation}" (${currentTestWord.lemma}). Напишите форму ${caseNames[testCase]} падежа, ${numNames[testNumber]} число.`;
                answerInput.value = '';
            }
        } else {
            currentScore += WRONG_PENALTY;
            showTemporaryMessage(resultDiv, `<span class="wrong" style="color:#ff8a80;">✗ Неверно. Правильный ответ: ${correct}. -5 баллов</span>`, false);
            const casesList = ["nom","gen","dat","acc","abl","voc"];
            const numbersList = ["sg","pl"];
            testCase = casesList[Math.floor(Math.random() * casesList.length)];
            testNumber = numbersList[Math.floor(Math.random() * numbersList.length)];
            const caseNames = { nom:'именительный', gen:'родительный', dat:'дательный', acc:'винительный', abl:'творительный/отложительный', voc:'звательный' };
            const numNames = { sg:'единственное', pl:'множественное' };
            document.getElementById('testQuestion').textContent =
                `Слово: "${currentTestWord.translation}" (${currentTestWord.lemma}). Напишите форму ${caseNames[testCase]} падежа, ${numNames[testNumber]} число.`;
            answerInput.value = '';
        }
        updateScoreDisplay();
    }

    // ---------- Тултипы ----------
    const tooltip = document.getElementById('smart-tooltip');
    function showTooltip(element, text, e) {
        tooltip.textContent = text;
        tooltip.style.opacity = '1';
        tooltip.style.visibility = 'visible';
        const rect = element.getBoundingClientRect();
        const spaceBelow = window.innerHeight - rect.bottom;
        tooltip.className = 'tooltip';
        if (spaceBelow > 50) {
            tooltip.classList.add('top');
            tooltip.style.top = (rect.bottom + window.scrollY + 5) + 'px';
            tooltip.style.left = (rect.left + rect.width/2 + window.scrollX) + 'px';
            tooltip.style.transform = 'translateX(-50%)';
        } else {
            tooltip.classList.add('bottom');
            tooltip.style.top = (rect.top + window.scrollY - 5) + 'px';
            tooltip.style.left = (rect.left + rect.width/2 + window.scrollX) + 'px';
            tooltip.style.transform = 'translate(-50%, -100%)';
        }
    }
    function hideTooltip() {
        tooltip.style.opacity = '0';
        tooltip.style.visibility = 'hidden';
    }
    document.addEventListener('mouseover', (e) => {
        const el = e.target.closest('[data-tooltip]');
        if (el) {
            const text = el.getAttribute('data-tooltip');
            if (text) showTooltip(el, text, e);
        }
    });
    document.addEventListener('mouseout', (e) => {
        if (e.target.closest('[data-tooltip]')) hideTooltip();
    });

    // ---------- Подсказки при вводе слова ----------
    const wordInput = document.getElementById('wordInput');
    const suggestionsList = document.getElementById('suggestionsList');
    let selectedSuggestionIndex = -1;
    let suggestionItems = [];

    // Создаём массив всех возможных вариантов для подсказок (уникальные строки)
    function buildSuggestionItems() {
        const items = [];
        const seen = new Set();
        for (let [rus, data] of Object.entries(dictionary)) {
            // русский ключ
            if (!seen.has(rus)) {
                items.push({ text: rus, type: 'русский', lemma: data.lemma });
                seen.add(rus);
            }
            // латинская лемма
            if (data.lemma && !seen.has(data.lemma)) {
                items.push({ text: data.lemma, type: 'латинский', lemma: data.lemma });
                seen.add(data.lemma);
            }
        }
        return items;
    }

    function rebuildSuggestions() {
        suggestionItems = buildSuggestionItems();
        // если поле ввода не пустое, обновить подсказки
        if (wordInput.value.trim() !== '') {
            updateSuggestions();
        }
    }

    function updateSuggestions() {
        const input = wordInput.value.trim().toLowerCase();
        if (!input) {
            hideSuggestions();
            return;
        }
        // Фильтруем items по началу строки (без учёта регистра)
        const filtered = suggestionItems.filter(item => item.text.toLowerCase().startsWith(input)).slice(0, 10);
        if (filtered.length === 0) {
            hideSuggestions();
            return;
        }
        // Отображаем
        let html = '';
        filtered.forEach((item, index) => {
            html += `<div class="suggestion-item" data-index="${index}" data-text="${item.text}" data-lemma="${item.lemma}">${item.text} <small>${item.type}</small></div>`;
        });
        suggestionsList.innerHTML = html;
        suggestionsList.classList.add('active');
        selectedSuggestionIndex = -1;
    }

    function hideSuggestions() {
        suggestionsList.classList.remove('active');
        suggestionsList.innerHTML = '';
        selectedSuggestionIndex = -1;
    }

    // Обработчик клика на подсказку
    suggestionsList.addEventListener('click', (e) => {
        const item = e.target.closest('.suggestion-item');
        if (item) {
            const text = item.getAttribute('data-text');
            wordInput.value = text;
            hideSuggestions();
            // wordInput.focus();
        }
    });

    // Навигация клавишами (стрелки вверх/вниз, Enter)
    wordInput.addEventListener('keydown', (e) => {
        const items = suggestionsList.querySelectorAll('.suggestion-item');
        if (items.length === 0) return;

        if (e.key === 'ArrowDown') {
            e.preventDefault();
            if (selectedSuggestionIndex < items.length - 1) {
                if (selectedSuggestionIndex >= 0) {
                    items[selectedSuggestionIndex].classList.remove('selected');
                }
                selectedSuggestionIndex++;
                items[selectedSuggestionIndex].classList.add('selected');
                // прокрутка, если нужно
                items[selectedSuggestionIndex].scrollIntoView({ block: 'nearest' });
            }
        } else if (e.key === 'ArrowUp') {
            e.preventDefault();
            if (selectedSuggestionIndex > 0) {
                items[selectedSuggestionIndex].classList.remove('selected');
                selectedSuggestionIndex--;
                items[selectedSuggestionIndex].classList.add('selected');
                items[selectedSuggestionIndex].scrollIntoView({ block: 'nearest' });
            } else if (selectedSuggestionIndex === 0) {
                items[selectedSuggestionIndex].classList.remove('selected');
                selectedSuggestionIndex = -1;
            }
        } else if (e.key === 'Enter' && selectedSuggestionIndex !== -1) {
            e.preventDefault();
            const selectedItem = items[selectedSuggestionIndex];
            const text = selectedItem.getAttribute('data-text');
            wordInput.value = text;
            hideSuggestions();
            // Можно сразу добавить слово? Оставим как есть.
        } else if (e.key === 'Escape') {
            hideSuggestions();
        }
    });

    // Скрывать подсказки при клике вне
    document.addEventListener('click', (e) => {
        if (!wordInput.contains(e.target) && !suggestionsList.contains(e.target)) {
            hideSuggestions();
        }
    });

    // При вводе обновляем подсказки
    wordInput.addEventListener('input', updateSuggestions);

    // При потере фокуса с небольшой задержкой, чтобы успеть кликнуть на подсказку
    wordInput.addEventListener('blur', () => {
        setTimeout(() => {
            if (!suggestionsList.contains(document.activeElement)) {
                hideSuggestions();
            }
        }, 200);
    });

    // ---------- Логика появления/исчезновения кнопки-паучка ----------
    const spiderButton = document.getElementById('spiderButton');
    function toggleSpiderButton() {
        const scrollY = window.scrollY;
        const windowHeight = window.innerHeight;
        const documentHeight = document.documentElement.scrollHeight;
        
        // Показываем кнопку, если прокручено больше половины окна от верха
        // и документ достаточно высокий (больше высоты окна)
        if (scrollY > windowHeight / 2 && documentHeight > windowHeight) {
            spiderButton.classList.add('visible');
        } else {
            spiderButton.classList.remove('visible');
        }
    }

    // Добавляем обработчик прокрутки
    window.addEventListener('scroll', toggleSpiderButton);
    // Вызываем один раз при загрузке для правильного начального состояния
    window.addEventListener('load', toggleSpiderButton);

    // ---------- Обработчики ----------
    document.getElementById('loadPhraseBtn').addEventListener('click', () => {
        const select = document.getElementById('phraseSelect');
        const phrase = select.value;
        if (!phrase) {
            showTemporaryMessage(document.getElementById('phraseMessage'), '⚠️ Выберите фразу.', false);
            return;
        }
        loadPhrase(phrase);
    });

    document.getElementById('addPhraseBtn').addEventListener('click', async () => {
        const inputText = document.getElementById('newPhraseInput').value.trim();
        const inputTranslation = document.getElementById('newPhraseTranslationInput').value.trim();
        if (!inputText) {
            showTemporaryMessage(document.getElementById('newPhraseMessage'), '⚠️ Введите фразу.', false);
            return;
        }
        if (!inputTranslation) {
            showTemporaryMessage(document.getElementById('newPhraseMessage'), '⚠️ Введите перевод фразы.', false);
            return;
        }
        await addNewPhrase(inputText, inputTranslation);
        document.getElementById('newPhraseInput').value = '';
        document.getElementById('newPhraseTranslationInput').value = '';
    });

    document.getElementById('addWordBtn').addEventListener('click', () => {
        const input = document.getElementById('wordInput');
        addWordFromInput(input.value);
    });

    document.getElementById('wordInput').addEventListener('keyup', (e) => {
        if (e.key === 'Enter' && selectedSuggestionIndex === -1) {
            // Если нет выбранной подсказки, то добавляем слово
            document.getElementById('addWordBtn').click();
        }
    });

    document.addEventListener('click', (e) => {
        if (e.target.classList.contains('deleteBtn')) {
            const id = parseInt(e.target.getAttribute('data-id'));
            myWords = myWords.filter(w => w.id !== id);
            saveWords();
            refreshWordsList();
            if (currentTestWord && currentTestWord.id === id) {
                currentTestWord = null;
                document.getElementById('testContent').style.display = 'none';
                document.getElementById('currentTestWordText').innerHTML = 'Текущее слово удалено.';
            }
        }
    });

    document.getElementById('startTestBtn').addEventListener('click', () => {
        const select = document.getElementById('testWordSelect');
        const id = parseInt(select.value);
        if (!id) { alert('Выберите слово.'); return; }
        const word = myWords.find(w => w.id === id);
        if (word) startTestWithWord(word);
    });

    document.getElementById('randomTestBtn').addEventListener('click', () => {
        if (myWords.length === 0) { alert('Нет слов.'); return; }
        const randomIndex = Math.floor(Math.random() * myWords.length);
        startTestWithWord(myWords[randomIndex]);
    });

    document.getElementById('checkTestBtn').addEventListener('click', checkAnswer);
    document.getElementById('testAnswer').addEventListener('keyup', (e) => {
        if (e.key === 'Enter') checkAnswer();
    });

    // ---------- Инициализация ----------
    window.onload = async () => {
        await loadServerData();
        rebuildSuggestions(); // перестроить подсказки после загрузки

        myWords = JSON.parse(localStorage.getItem('latinWords')) || [];
        // Убираем возможные дубли в myWords по лемме (если вдруг закрались)
        const uniqueWords = [];
        const seenLemmas = new Set();
        myWords.forEach(w => {
            if (!seenLemmas.has(w.lemma)) {
                seenLemmas.add(w.lemma);
                uniqueWords.push(w);
            }
        });
        if (uniqueWords.length !== myWords.length) {
            myWords = uniqueWords;
            saveWords();
        }
        if (myWords.length === 0) {
            myWords.push({ id: 1, lemma: 'puella', stem: 'puell', translation: 'девочка', declension: '1', pronunciation: 'пуэ́лля' });
            saveWords();
        }
        refreshWordsList();
        updateWordSelector();
        updateScoreDisplay();
    };
</script>
</body>
</html>
HTML_EOF
}

# Генерируем HTML
generate_html

echo "✅ Сервер запущен: http://$SERVER_HOST:$SERVER_PORT"
echo "📁 Файл: /tmp/research_page.html"
echo "👀 Watchdog следит за изменениями в: $SCRIPT_DIR/"
echo "✏️  Измените этот скрипт → HTML обновится автоматически"
echo "🛑 Остановка: Ctrl+C"

# =============================================================================
# PYTHON-СЕРВЕР С ПОДДЕРЖКОЙ POST-ЗАПРОСОВ И WATCHDOG, АВТОМАТИЧЕСКАЯ МИГРАЦИЯ
# =============================================================================
cd /tmp && python3 -c "
import http.server
import socketserver
import os
import json
import time
import sys
from watchdog.observers import Observer
from watchdog.events import FileSystemEventHandler

# ---------- Пути ----------
DATA_FILE = '/tmp/data.json'
SCRIPT_DIR = '$SCRIPT_DIR'
HOME_DATA = os.path.join(SCRIPT_DIR, 'latin_trainer_data', 'data.json')
PORT = 8080
SCRIPT_NAME = '$SCRIPT_NAME'

# ---------- Разрешаем переиспользование порта ----------
socketserver.TCPServer.allow_reuse_address = True

def load_data():
    try:
        with open(DATA_FILE, 'r', encoding='utf-8') as f:
            return json.load(f)
    except:
        return {'dictionary': {}, 'phrases': []}

def save_data(data):
    with open(DATA_FILE, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    # Сохраняем в папку рядом со скриптом
    os.makedirs(os.path.dirname(HOME_DATA), exist_ok=True)
    with open(HOME_DATA, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    print('✅ Данные сохранены в постоянное хранилище:', HOME_DATA)

# Функция для миграции старого формата phrases (массив строк) в новый (массив объектов)
def migrate_phrases(data):
    changed = False
    if 'phrases' in data and isinstance(data['phrases'], list):
        if data['phrases'] and isinstance(data['phrases'][0], str):
            # Старый формат: массив строк. Преобразуем в объекты с пустым переводом.
            data['phrases'] = [{'text': p, 'translation': ''} for p in data['phrases']]
            changed = True
            print('🔄 Выполнена миграция phrases из старого формата.')
    return data, changed

# Загружаем, мигрируем и сохраняем при необходимости
data = load_data()
data, migrated = migrate_phrases(data)
if migrated:
    save_data(data)

class CustomHandler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        try:
            if self.path == '/research_page.html':
                try:
                    with open('research_page.html', 'rb') as f:
                        content = f.read()
                    self.send_response(200)
                    self.send_header('Content-type', 'text/html; charset=utf-8')
                    self.end_headers()
                    self.wfile.write(content)
                except:
                    self.send_error(404, 'File not found')
            elif self.path == '/data.json':
                try:
                    with open(DATA_FILE, 'rb') as f:
                        content = f.read()
                    self.send_response(200)
                    self.send_header('Content-type', 'application/json')
                    self.end_headers()
                    self.wfile.write(content)
                except:
                    self.send_error(404, 'Data file not found')
            else:
                self.send_error(404, 'Not found')
        except (BrokenPipeError, ConnectionResetError):
            # Игнорируем разрывы соединения (клиент закрыл вкладку и т.п.)
            pass
        except Exception as e:
            # Для других ошибок можно залогировать, но не прерывать сервер
            print('Ошибка в do_GET:', e, file=sys.stderr)

    def do_POST(self):
        try:
            if self.path == '/save_data':
                content_length = int(self.headers['Content-Length'])
                post_data = self.rfile.read(content_length)
                try:
                    new_data = json.loads(post_data.decode('utf-8'))
                    save_data(new_data)
                    self.send_response(200)
                    self.send_header('Content-type', 'application/json')
                    self.end_headers()
                    self.wfile.write(json.dumps({'status': 'ok'}).encode())
                except Exception as e:
                    self.send_response(500)
                    self.end_headers()
                    self.wfile.write(str(e).encode())
            else:
                self.send_error(404)
        except (BrokenPipeError, ConnectionResetError):
            pass
        except Exception as e:
            print('Ошибка в do_POST:', e, file=sys.stderr)

    def log_message(self, format, *args):
        # Отключаем вывод стандартных логов
        pass

class ScriptHandler(FileSystemEventHandler):
    def on_modified(self, event):
        if os.path.basename(event.src_path) == SCRIPT_NAME:
            print(f'\n🔄 Скрипт изменён: {SCRIPT_NAME}')
            print('   Пожалуйста, перезапустите сервер (Ctrl+C и заново).')

with socketserver.TCPServer(('localhost', PORT), CustomHandler) as httpd:
    print(f'🔐 Сервер запущен. Доступен: http://localhost:{PORT}/research_page.html')
    print(f'📄 Файл данных: {DATA_FILE} (синхронизируется с {HOME_DATA})')
    
    observer = Observer()
    event_handler = ScriptHandler()
    observer.schedule(event_handler, path=SCRIPT_DIR, recursive=False)
    observer.start()
    print(f'👀 Наблюдатель запущен. Слежу за изменениями в: {SCRIPT_DIR}/')
    
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print('\n🛑 Останавливаю наблюдателя...')
        observer.stop()
    observer.join()
    print('🛑 Сервер остановлен.')
"