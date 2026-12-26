PUZZLES = {
  "1" => {
    name: "Легкий",
    board: [,
 ,
 ,
      [4, 0, 0, 1]
    ],
    solution: [,
 ,
 ,
      [4, 3, 2, 1]
    ]
  },
  "2" => {
    name: "Середній",
    board: [,
 ,
 ,
      [0, 0, 3, 0]
    ],
    solution: [,
 , # коректуємо нижче на валідний розв'язок,
      [2, 4, 3, 1]
    ]
  }
}.freeze

# Виправлений валідний пазл середнього рівня:
PUZZLES["2"][:board].replace([,
 ,
 ,
  [0, 0, 4, 0]
])
PUZZLES["2"][:solution].replace([,
 ,
 ,
  [2, 1, 3, 4]
])

def print_board(board, fixed_mask)
  puts "\n    1 2   3 4"
  puts "  +-----+-----+"
  board.each_with_index do |row, r|
    line = "#{r + 1} | "
    row.each_with_index do |val, c|
      cell = val.zero? ? "." : val.to_s
      line += "#{cell} "
      line += "| " if c == 1
    end
    puts "#{line}|"
    puts "  +-----+-----+" if r == 1
  end
  puts "  +-----+-----+"
end

def valid_move?(board, row, col, num)
  # Перевірка рядка
  return false if board[row].include?(num)

  # Перевірка стовпця
  4.times do |r|
    return false if board[r][col] == num
  end

  # Перевірка блоку 2x2
  start_row = (row / 2) * 2
  start_col = (col / 2) * 2
  (start_row...(start_row + 2)).each do |r|
    (start_col...(start_col + 2)).each do |c|
      return false if board[r][c] == num
    end
  end

  true
end

def solved?(board, solution)
  board == solution
end

def give_hint(board, solution, history)
  empty_cells = []
  4.times do |r|
    4.times do |c|
      empty_cells << [r, c] if board[r][c].zero?
    end
  end

  return false if empty_cells.empty?

  r, c = empty_cells.sample
  correct_val = solution[r][c]
  history << [r, c, board[r][c]]
  board[r][c] = correct_val
  puts "💡 Підказка: у рядок #{r + 1}, стовпець #{c + 1} вставлено число #{correct_val}."
  true
end

def select_difficulty
  loop do
    puts "Оберіть рівень складності:"
    puts "1 — Легкий"
    puts "2 — Середній"
    print "Ваш вибір (1 або 2): "
    choice = gets.chomp.strip
    return PUZZLES[choice] if PUZZLES.key?(choice)

    puts "Помилка: введіть 1 або 2.\n\n"
  end
end

def play_sudoku
  puts "=== Гра «Судоку 4×4» ==="
  puzzle = select_difficulty

  # Глибоке копіювання початкового поля
  board = puzzle[:board].map(&:dup)
  solution = puzzle[:solution]
  fixed_mask = puzzle[:board].map { |row| row.map { |val| !val.zero? } }

  history = []
  moves = 0
  errors = 0

  puts "\nРівень: #{puzzle[:name]}"
  puts "Формат ходу: <рядок> <стовпець> <число> (наприклад: 1 2 3)"
  puts "Додаткові команди: 'підказка' (hint), 'назад' (undo), 'вихід' (exit)"

  loop do
    print_board(board, fixed_mask)

    if solved?(board, solution)
      puts "\n🎉 Вітаємо! Ви успішно розв'язали Судоку!"
      puts "Статистика: зроблено ходів — #{moves}, помилок — #{errors}."
      break
    end

    print "\nВаш хід або команда: "
    input = gets.chomp.strip.downcase

    case input
    when "вихід", "exit", "quit", "q"
      puts "\nГру завершено достроково. Ходів: #{moves}, помилок: #{errors}."
      break
    when "назад", "undo"
      if history.empty?
        puts "Немає ходів для скасування."
      else
        r, c, prev_val = history.pop
        board[r][c] = prev_val
        puts "↩️ Останній хід скасовано (рядок #{r + 1}, стовпець #{c + 1})."
      end
      next
    when "підказка", "hint"
      moves += 1 if give_hint(board, solution, history)
      next
    end

    parts = input.split
    unless parts.size == 3 && parts.all? { |p| p.match?(/^[1-4]$/) }
      puts "Помилка вводу: введіть три числа від 1 до 4 через пробіл (рядок стовпець число) або команду."
      errors += 1
      next
    end

    row, col, num = parts.map { |p| p.to_i - 1 }
    num += 1 # повертаємо значення в діапазон 1..4

    if fixed_mask[row][col]
      puts "⛔ Заборонено: клітинка (#{row + 1}, #{col + 1}) містить початкове число!"
      errors += 1
      next
    end

    # Тимчасово очищаємо клітинку перед перевіркою, якщо гравець перезаписує свій попередній хід
    old_val = board[row][col]
    board[row][col] = 0

    if valid_move?(board, row, col, num)
      history << [row, col, old_val]
      board[row][col] = num
      moves += 1
    else
      board[row][col] = old_val
      puts "❌ Неправильний хід: число #{num} вже є у цьому рядку, стовпці або блоці 2×2!"
      errors += 1
    end
  end
end

# Запуск гри
play_sudoku