MAX_ATTEMPTS = 7

def play_round
  secret_number = rand(1..100)
  attempts = 0

  puts "\nЯ загадав число від 1 до 100. У вас є #{MAX_ATTEMPTS} спроб!"

  loop do
    print "Спроба #{attempts + 1}/#{MAX_ATTEMPTS}. Введіть ваше припущення: "
    input = gets.chomp

    # Перевірка, чи ввів користувач ціле число від 1 до 100
    unless input.match?(/^\d+$/) && input.to_i.between?(1, 100)
      puts "Помилка: введіть ціле число від 1 до 100."
      next
    end

    guess = input.to_i
    attempts += 1

    if guess == secret_number
      puts "🎉 Вгадано! Загадане число: #{secret_number}."
      puts "Ви впоралися за #{attempts} спроб(и)."
      break
    elsif attempts >= MAX_ATTEMPTS
      puts "😢 Спроби закінчилися! Ви програли. Загадане число було: #{secret_number}."
      break
    elsif guess < secret_number
      puts "Більше!"
    else
      puts "Менше!"
    end
  end
end

def play_game
  puts "=== Гра «Вгадай число» ==="

  loop do
    play_round

    print "\nБажаєте зіграти ще раз? (так / ні): "
    answer = gets.chomp.downcase
    break unless %w[так y yes +].include?(answer)
  end

  puts "Дякуємо за гру! До зустрічі!"
end

# Запуск гри
play_game