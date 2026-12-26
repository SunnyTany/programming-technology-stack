CHOICES = %w[Камінь Ножиці Папір].freeze

# Правила перемог: ключ перемагає значення
WINNING_RULES = {
  "Камінь" => "Ножиці",
  "Ножиці" => "Папір",
  "Папір"  => "Камінь"
}.freeze

def normalize_choice(input)
  case input.strip.downcase
  when "камінь", "1", "к" then "Камінь"
  when "ножиці", "2", "н" then "Ножиці"
  when "папір", "3", "п"  then "Папір"
  else nil
  end
end

def determine_winner(user_choice, computer_choice)
  return :draw if user_choice == computer_choice
  return :user if WINNING_RULES[user_choice] == computer_choice

  :computer
end

def print_stats(stats)
  puts "\n--- Поточна статистика ---"
  puts "Зіграно раундів: #{stats[:rounds]}"
  puts "Ваші перемоги:   #{stats[:user_wins]}"
  puts "Перемоги ПК:     #{stats[:computer_wins]}"
  puts "Нічиї:           #{stats[:draws]}"
  puts "--------------------------"
end

def play_game
  stats = {
    rounds: 0,
    user_wins: 0,
    computer_wins: 0,
    draws: 0
  }

  puts "=== Гра «Камінь, ножиці, папір» ==="
  puts "Доступні варіанти: Камінь (1), Ножиці (2), Папір (3)."
  puts "Для виходу з гри введіть: вихід"

  loop do
    print "\nВаш вибір: "
    raw_input = gets.chomp

    break if %w[вихід exit quit q].include?(raw_input.strip.downcase)

    user_choice = normalize_choice(raw_input)

    unless user_choice
      puts "Помилка: введіть «Камінь», «Ножиці», «Папір» або цифру від 1 до 3."
      next
    end

    computer_choice = CHOICES.sample
    puts "Вибір комп'ютера: #{computer_choice}"

    result = determine_winner(user_choice, computer_choice)
    stats[:rounds] += 1

    case result
    when :user
      stats[:user_wins] += 1
      puts "Ви перемогли!"
    when :computer
      stats[:computer_wins] += 1
      puts "Комп'ютер переміг!"
    when :draw
      stats[:draws] += 1
      puts "Нічия!"
    end

    print_stats(stats)
  end

  puts "\nГру завершено! Фінальний рахунок:"
  print_stats(stats)
end

# Запуск гри
play_game