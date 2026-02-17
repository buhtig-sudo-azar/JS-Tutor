#!/bin/bash
# research_latin.sh - Латинский стенд: сравнение 4 подходов к хранению данных

set -e
SERVER_HOST="localhost"
SERVER_PORT="8080"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPT_NAME="$(basename "$0")"

generate_html() {
    cat > /tmp/research_page.html <<'HTML_EOF'
<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <title>Латинский стенд: сравнение подходов</title>
    <style>
        body { font-family: Arial; margin: 2rem; }
        .approach { margin-bottom: 3rem; border-bottom: 2px solid #ccc; padding-bottom: 2rem; }
        h2 { color: #4CAF50; }
        table { border-collapse: collapse; margin: 1rem 0; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: center; }
        th { background: #4CAF50; color: white; }
        .tooltip {
            position: fixed; z-index: 9999; pointer-events: none;
            opacity: 0; visibility: hidden;
            background: rgba(0,0,0,0.85); color: white;
            padding: 8px 12px; border-radius: 4px;
            font-size: 14px; max-width: 300px;
            transition: opacity 0.2s ease, visibility 0.2s;
        }
        .tooltip::after {
            content: ''; position: absolute; top: 100%; left: 50%;
            transform: translateX(-50%);
            border: 6px solid transparent;
            border-top-color: rgba(0,0,0,0.85);
        }
        .badge {
            display: inline-block;
            background: #4CAF50;
            color: white;
            padding: 2px 8px;
            border-radius: 4px;
            font-size: 0.8rem;
            margin-left: 10px;
        }
    </style>
</head>
<body>
    <h1>Сравнение подходов к хранению данных <span class="badge">puella (1 склонение)</span></h1>
    
    <div id="global-tooltip" class="tooltip"></div>

    <!-- Контейнеры для таблиц -->
    <div id="approach-A" class="approach">
        <h2>Подход А: Плоская таблица <span class="badge">каждая ячейка отдельный объект</span></h2>
        <table id="table-A">
            <thead><tr><th>Число</th><th>Nom</th><th>Gen</th><th>Dat</th><th>Acc</th><th>Abl</th><th>Voc</th></tr></thead>
            <tbody></tbody>
        </table>
    </div>

    <div id="approach-B" class="approach">
        <h2>Подход Б: Словарь форм <span class="badge">один объект на слово, внутри группировка</span></h2>
        <table id="table-B">
            <thead><tr><th>Число</th><th>Nom</th><th>Gen</th><th>Dat</th><th>Acc</th><th>Abl</th><th>Voc</th></tr></thead>
            <tbody></tbody>
        </table>
    </div>

    <div id="approach-C" class="approach">
        <h2>Подход В: Матрица окончаний <span class="badge">основа + окончания</span></h2>
        <table id="table-C">
            <thead><tr><th>Число</th><th>Nom</th><th>Gen</th><th>Dat</th><th>Acc</th><th>Abl</th><th>Voc</th></tr></thead>
            <tbody></tbody>
        </table>
    </div>

    <div id="approach-D" class="approach">
        <h2>Подход Г: SQL-подобный <span class="badge">слова и окончания в разных массивах</span></h2>
        <table id="table-D">
            <thead><tr><th>Число</th><th>Nom</th><th>Gen</th><th>Dat</th><th>Acc</th><th>Abl</th><th>Voc</th></tr></thead>
            <tbody></tbody>
        </table>
    </div>

    <script>
        // ========== ДАННЫЕ ДЛЯ ПОДХОДА А ==========
        const dataA = [
            { word: "puella", case: "nom", number: "sg", form: "puella", translation: "девочка (кто?)", pron: "пуэлля" },
            { word: "puella", case: "gen", number: "sg", form: "puellae", translation: "девочки (кого?)", pron: "пуэлле" },
            { word: "puella", case: "dat", number: "sg", form: "puellae", translation: "девочке (кому?)", pron: "пуэлле" },
            { word: "puella", case: "acc", number: "sg", form: "puellam", translation: "девочку (кого?)", pron: "пуэллям" },
            { word: "puella", case: "abl", number: "sg", form: "puellā",  translation: "девочкой (кем?)", pron: "пуэлля" },
            { word: "puella", case: "voc", number: "sg", form: "puella",  translation: "девочка! (зват.)", pron: "пуэлля" },
            { word: "puella", case: "nom", number: "pl", form: "puellae",  translation: "девочки (кто?)", pron: "пуэлле" },
            { word: "puella", case: "gen", number: "pl", form: "puellārum", translation: "девочек (кого?)", pron: "пуэллярум" },
            { word: "puella", case: "dat", number: "pl", form: "puellīs",  translation: "девочкам (кому?)", pron: "пуэллис" },
            { word: "puella", case: "acc", number: "pl", form: "puellās",  translation: "девочек (кого?)", pron: "пуэлляс" },
            { word: "puella", case: "abl", number: "pl", form: "puellīs",  translation: "девочками (кем?)", pron: "пуэллис" },
            { word: "puella", case: "voc", number: "pl", form: "puellae",  translation: "девочки! (зват.)", pron: "пуэлле" }
        ];

        // ========== ДАННЫЕ ДЛЯ ПОДХОДА Б ==========
        const dataB = {
            puella: {
                translation: "девочка",
                forms: {
                    sg: {
                        nom: { form: "puella", pron: "пуэлля" },
                        gen: { form: "puellae", pron: "пуэлле" },
                        dat: { form: "puellae", pron: "пуэлле" },
                        acc: { form: "puellam", pron: "пуэллям" },
                        abl: { form: "puellā",  pron: "пуэлля" },
                        voc: { form: "puella",  pron: "пуэлля" }
                    },
                    pl: {
                        nom: { form: "puellae",  pron: "пуэлле" },
                        gen: { form: "puellārum", pron: "пуэллярум" },
                        dat: { form: "puellīs",  pron: "пуэллис" },
                        acc: { form: "puellās",  pron: "пуэлляс" },
                        abl: { form: "puellīs",  pron: "пуэллис" },
                        voc: { form: "puellae",  pron: "пуэлле" }
                    }
                }
            }
        };

        // ========== ДАННЫЕ ДЛЯ ПОДХОДА В ==========
        const dataC = {
            puella: {
                stem: "puell",
                translation: "девочка",
                endings: {
                    sg: { nom: "a", gen: "ae", dat: "ae", acc: "am", abl: "ā", voc: "a" },
                    pl: { nom: "ae", gen: "ārum", dat: "īs", acc: "ās", abl: "īs", voc: "ae" }
                },
                pron_stem: "пуэлл",
                pron_endings: {
                    sg: { nom: "я", gen: "э", dat: "э", acc: "ям", abl: "я", voc: "я" },
                    pl: { nom: "э", gen: "ярум", dat: "ис", acc: "яс", abl: "ис", voc: "э" }
                }
            }
        };

        // ========== ДАННЫЕ ДЛЯ ПОДХОДА Г ==========
        const words = [
            { id: 1, lemma: "puella", stem: "puell", translation: "девочка", pron_base: "пуэлл" }
        ];
        const endings = [
            { word_id: 1, case: "nom", number: "sg", ending: "a",  pron: "я" },
            { word_id: 1, case: "gen", number: "sg", ending: "ae", pron: "э" },
            { word_id: 1, case: "dat", number: "sg", ending: "ae", pron: "э" },
            { word_id: 1, case: "acc", number: "sg", ending: "am", pron: "ям" },
            { word_id: 1, case: "abl", number: "sg", ending: "ā",  pron: "я" },
            { word_id: 1, case: "voc", number: "sg", ending: "a",  pron: "я" },
            { word_id: 1, case: "nom", number: "pl", ending: "ae",  pron: "э" },
            { word_id: 1, case: "gen", number: "pl", ending: "ārum", pron: "ярум" },
            { word_id: 1, case: "dat", number: "pl", ending: "īs",  pron: "ис" },
            { word_id: 1, case: "acc", number: "pl", ending: "ās",  pron: "яс" },
            { word_id: 1, case: "abl", number: "pl", ending: "īs",  pron: "ис" },
            { word_id: 1, case: "voc", number: "pl", ending: "ae",  pron: "э" }
        ];

        const cases = ["nom", "gen", "dat", "acc", "abl", "voc"];
        const numbers = ["sg", "pl"];

        // ========== ФУНКЦИЯ ДЛЯ ПОДХОДА А ==========
        function buildTableA() {
            const tbody = document.querySelector('#table-A tbody');
            tbody.innerHTML = '';
            numbers.forEach(num => {
                const row = document.createElement('tr');
                const numCell = document.createElement('td');
                numCell.textContent = num === 'sg' ? 'Ед.ч.' : 'Мн.ч.';
                row.appendChild(numCell);
                cases.forEach(c => {
                    const cell = document.createElement('td');
                    const item = dataA.find(d => d.case === c && d.number === num);
                    if (item) {
                        cell.textContent = item.form;
                        cell.setAttribute('data-tooltip', `${item.translation}\nПроизношение: ${item.pron}`);
                    } else {
                        cell.textContent = '—';
                    }
                    row.appendChild(cell);
                });
                tbody.appendChild(row);
            });
        }

        // ========== ФУНКЦИЯ ДЛЯ ПОДХОДА Б ==========
        function buildTableB() {
            const tbody = document.querySelector('#table-B tbody');
            tbody.innerHTML = '';
            numbers.forEach(num => {
                const row = document.createElement('tr');
                const numCell = document.createElement('td');
                numCell.textContent = num === 'sg' ? 'Ед.ч.' : 'Мн.ч.';
                row.appendChild(numCell);
                cases.forEach(c => {
                    const cell = document.createElement('td');
                    const item = dataB.puella.forms[num][c];
                    if (item) {
                        cell.textContent = item.form;
                        cell.setAttribute('data-tooltip', `${dataB.puella.translation} (${num}, ${c})\nПроизношение: ${item.pron}`);
                    } else {
                        cell.textContent = '—';
                    }
                    row.appendChild(cell);
                });
                tbody.appendChild(row);
            });
        }

        // ========== ФУНКЦИЯ ДЛЯ ПОДХОДА В ==========
        function buildTableC() {
            const tbody = document.querySelector('#table-C tbody');
            tbody.innerHTML = '';
            numbers.forEach(num => {
                const row = document.createElement('tr');
                const numCell = document.createElement('td');
                numCell.textContent = num === 'sg' ? 'Ед.ч.' : 'Мн.ч.';
                row.appendChild(numCell);
                cases.forEach(c => {
                    const cell = document.createElement('td');
                    const word = dataC.puella;
                    const ending = word.endings[num][c];
                    if (ending) {
                        const form = word.stem + ending;
                        const pron = word.pron_stem + word.pron_endings[num][c];
                        cell.textContent = form;
                        cell.setAttribute('data-tooltip', `${word.translation} (${num}, ${c})\nПроизношение: ${pron}`);
                    } else {
                        cell.textContent = '—';
                    }
                    row.appendChild(cell);
                });
                tbody.appendChild(row);
            });
        }

        // ========== ФУНКЦИЯ ДЛЯ ПОДХОДА Г ==========
        function buildTableD() {
            const tbody = document.querySelector('#table-D tbody');
            tbody.innerHTML = '';
            numbers.forEach(num => {
                const row = document.createElement('tr');
                const numCell = document.createElement('td');
                numCell.textContent = num === 'sg' ? 'Ед.ч.' : 'Мн.ч.';
                row.appendChild(numCell);
                cases.forEach(c => {
                    const cell = document.createElement('td');
                    const word = words[0];
                    const ending = endings.find(e => e.word_id === word.id && e.case === c && e.number === num);
                    if (ending) {
                        const form = word.stem + ending.ending;
                        cell.textContent = form;
                        cell.setAttribute('data-tooltip', `${word.translation} (${num}, ${c})\nПроизношение: ${word.pron_base + ending.pron}`);
                    } else {
                        cell.textContent = '—';
                    }
                    row.appendChild(cell);
                });
                tbody.appendChild(row);
            });
        }

        // ========== ЕДИНЫЙ TOOLTIP ==========
        const tooltip = document.getElementById('global-tooltip');
        document.addEventListener('mouseover', (e) => {
            const cell = e.target.closest('td');
            if (cell && cell.dataset.tooltip) {
                tooltip.textContent = cell.dataset.tooltip;
                tooltip.style.opacity = '1';
                tooltip.style.visibility = 'visible';
                tooltip.style.left = (e.clientX + 10) + 'px';
                tooltip.style.top = (e.clientY + 10) + 'px';
            }
        });
        document.addEventListener('mouseout', (e) => {
            if (e.target.closest('td')) {
                tooltip.style.opacity = '0';
                tooltip.style.visibility = 'hidden';
            }
        });

        // Строим все таблицы
        buildTableA();
        buildTableB();
        buildTableC();
        buildTableD();
    </script>
</body>
</html>
HTML_EOF
}

# Генерируем начальный HTML
generate_html

echo "✅ Сервер запущен: http://$SERVER_HOST:$SERVER_PORT"
echo "📁 Файл: /tmp/research_page.html"
echo "👀 Watchdog следит за изменениями в: $SCRIPT_DIR/"
echo "✏️  Измените этот скрипт → HTML обновится автоматически"
echo "🛑 Остановка: Ctrl+C"

cd /tmp && python3 -c "
import http.server
import socketserver
import os
import time
import subprocess
from watchdog.observers import Observer
from watchdog.events import FileSystemEventHandler

class ScriptHandler(FileSystemEventHandler):
    def on_modified(self, event):
        if os.path.basename(event.src_path) == '$SCRIPT_NAME':
            print(f'\\n🔄 Скрипт изменён: $SCRIPT_NAME')
            print('   Перегенерирую HTML...')
            try:
                script_path = os.path.join('$SCRIPT_DIR', '$SCRIPT_NAME')
                with open(script_path, 'r') as f:
                    content = f.read()
                start_marker = \"cat > /tmp/research_page.html <<'HTML_EOF'\"
                end_marker = \"HTML_EOF\"
                start_idx = content.find(start_marker)
                if start_idx != -1:
                    start_idx += len(start_marker)
                    end_idx = content.find(end_marker, start_idx)
                    if end_idx != -1:
                        html_content = content[start_idx:end_idx].strip()
                        with open('/tmp/research_page.html', 'w') as f:
                            f.write(html_content)
                        print('✅ HTML перегенерирован')
                        StrictHandler.reload_content()
                    else:
                        print('❌ Не найден конец HTML блока')
                else:
                    print('❌ Не найден HTML блок в скрипте')
            except Exception as e:
                print(f'❌ Ошибка: {e}')

class StrictHandler(http.server.BaseHTTPRequestHandler):
    cached_content = None
    
    @classmethod
    def reload_content(cls):
        try:
            with open('research_page.html', 'rb') as f:
                cls.cached_content = f.read()
            print('✅ Контент обновлён в кэше')
            return True
        except Exception as e:
            print(f'❌ Ошибка загрузки контента: {e}')
            return False
    
    def do_GET(self):
        if self.path == '/research_page.html':
            if self.cached_content is None:
                self.reload_content()
            self.send_response(200)
            self.send_header('Content-type', 'text/html; charset=utf-8')
            self.end_headers()
            self.wfile.write(self.cached_content)
        else:
            self.send_error(404, 'File not found')
    
    def log_message(self, format, *args):
        pass

with socketserver.TCPServer(('$SERVER_HOST', $SERVER_PORT), StrictHandler) as httpd:
    print('🔐 Сервер запущен. Листинг директорий ЗАПРЕЩЁН.')
    print(f'📄 Доступен только: http://$SERVER_HOST:$SERVER_PORT/research_page.html')
    
    observer = Observer()
    event_handler = ScriptHandler()
    observer.schedule(event_handler, path='$SCRIPT_DIR', recursive=False)
    observer.start()
    print(f'👀 Наблюдатель запущен. Слежу за изменениями в: $SCRIPT_DIR/')
    
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print('\\n🛑 Останавливаю наблюдателя...')
        observer.stop()
    observer.join()
    print('🛑 Сервер остановлен.')
"