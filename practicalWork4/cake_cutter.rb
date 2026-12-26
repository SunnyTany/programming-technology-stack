def cut_cake(cake)
  # Розбиваємо рядок пирога на масив рядків та прибираємо зайві пробіли з боків
  grid = cake.strip.lines.map(&:strip).reject(&:empty?)
  return [] if grid.empty?

  rows = grid.size
  cols = grid[0].size

  # Рахуємо загальну кількість родзинок (підтримуємо як латинську 'o', так і кириличну 'о')
  raisins = 0
  grid.each_with_index do |row, r|
    row.each_char.with_index do |ch, c|
      if ch == 'o' || ch == 'о'
        grid[r][c] = 'o' # уніфікуємо символ
        raisins += 1
      end
    end
  end

  total_area = rows * cols
  # Перевірка, чи можна поділити площу порівну між усіма родзинками
  return [] if raisins <= 1 || total_area % raisins != 0

  target_area = total_area / raisins

  # Знаходимо всі можливі прямокутні розміри [висота, ширина] для заданої площі
  # Сортуємо за спаданням ширини (w), щоб перше знайдене рішення мало максимальну ширину першого шматка
  dimensions = []
  (1..rows).each do |h|
    next unless (target_area % h).zero?

    w = target_area / h
    dimensions << [h, w] if w <= cols
  end
  dimensions.sort_by! { |_h, w| -w }

  # Масив для відстеження вже відрізаних клітинок пирога
  visited = Array.new(rows) { Array.new(cols, false) }

  # Рекурсивний пошук розрізання (backtracking)
  solve = lambda do |pieces_left|
    return [] if pieces_left.zero?

    # Знаходимо першу невідрізану клітинку (зверху вниз, зліва направо)
    start_r = nil
    start_c = nil
    rows.times do |r|
      cols.times do |c|
        unless visited[r][c]
          start_r = r
          start_c = c
          break
        end
      end
      break if start_r
    end

    # Перебираємо всі прямокутні форми (від найширших до найвужчих)
    dimensions.each do |h, w|
      next if start_r + h > rows || start_c + w > cols

      valid = true
      raisin_count = 0

      # Перевіряємо, чи вільний прямокутник і скільки в ньому родзинок
      (start_r...(start_r + h)).each do |r|
        (start_c...(start_c + w)).each do |c|
          if visited[r][c]
            valid = false
            break
          end
          raisin_count += 1 if grid[r][c] == 'o'
        end
        break unless valid
      end

      # У шматку має бути рівно 1 родзинка
      next unless valid && raisin_count == 1

      # Позначаємо клітинки як зайняті
      (start_r...(start_r + h)).each do |r|
        (start_c...(start_c + w)).each { |c| visited[r][c] = true }
      end

      # Рекурсивно шукаємо розріз для решти пирога
      rest = solve.call(pieces_left - 1)
      unless rest.nil?
        piece = (start_r...(start_r + h)).map { |r| grid[r][start_c, w] }.join("\n")
        return [piece] + rest
      end

      # Відкат (backtrack), якщо далі рішення не склалося
      (start_r...(start_r + h)).each do |r|
        (start_c...(start_c + w)).each { |c| visited[r][c] = false }
      end
    end

    nil
  end

  solve.call(raisins) || []
end

# Допоміжний метод для красивого виводу результату в консоль
def print_result(title, result)
  puts "=== #{title} ==="
  puts "["
  result.each_with_index do |piece, idx|
    indented = piece.lines.map { |line| "  #{line.chomp}" }.join("\n")
    puts indented
    puts "  ," if idx < result.size - 1
  end
  puts "]\n\n"
end

# --- Перевірка на прикладах з умови ---

cake1 = <<~CAKE
  ........
  ..o.....
  ...o....
  ........
CAKE

cake2 = <<~CAKE
  .o......
  ......o.
  ....o...
  ..o.....
CAKE

cake3 = <<~CAKE
  .o.o....
  ........
  ....o...
  ........
  .....o..
  ........
CAKE

print_result("Приклад 1 (2 родзинки)", cut_cake(cake1))
print_result("Приклад 2 (4 родзинки, вибір ширини)", cut_cake(cake2))
print_result("Приклад 3 (різні форми шматків)", cut_cake(cake3))