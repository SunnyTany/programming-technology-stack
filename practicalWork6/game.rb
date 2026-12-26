require_relative 'board'
require_relative 'errors'

module Battleship
  class Game
    def initialize
      @stats = { wins: 0, losses: 0 }
    end

    def start
      loop do
        puts "\n=== 🚢 МОРСЬКИЙ БІЙ ==="
        puts "1. Нова гра"
        puts "2. Правила гри"
        puts "3. Статистика перемог і поразок"
        puts "4. Вихід"
        print "Оберіть пункт меню: "

        choice = gets&.chomp&.strip
        case choice
        when '1' then play_match
        when '2' then show_rules
        when '3' then show_stats
        when '4'
          puts 'Дякуємо за гру! До зустрічі!'
          break
        else
          puts 'Помилка: оберіть пункт від 1 до 4.'
        end
      end
    end

    private

    def play_match
      player_board = Board.new
      computer_board = Board.new
      # Масив усіх доступних координат для комп'ютера (гарантує відсутність повторів)
      computer_targets = (0...Board::SIZE).to_a.product((0...Board::SIZE).to_a).shuffle

      puts "\nКораблі розставлені! Бій розпочато."
      puts "Вводьте координати у форматі A1..J10 (або 'вихід' для завершення матчу)."

      loop do
        display_boards(player_board, computer_board)

        # --- Хід гравця ---
        player_turn_done = false
        until player_turn_done
          print "\nВаш постріл (наприклад, B5): "
          input = gets&.chomp&.strip

          if %w[вихід exit quit].include?(input&.downcase)
            puts 'Матч перервано.'
            return
          end

          begin
            row, col = parse_coordinates(input)
            result = computer_board.shoot(row, col)
            handle_shot_message('Ви', result)
            player_turn_done = true
          rescue GameError => e
            puts "⚠️ #{e.message} Спробуйте ще раз."
          end
        end

        if computer_board.all_ships_sunk?
          display_boards(player_board, computer_board)
          puts "\n🎉 ПЕРЕМОГА! Ви знищили весь флот супротивника!"
          @stats[:wins] += 1
          break
        end

        # --- Хід комп'ютера ---
        comp_row, comp_col = computer_targets.pop
        # Пропускаємо клітинки, які вже були автоматично відкриті навколо потопленого корабля
        while true
          begin
            comp_result = player_board.shoot(comp_row, comp_col)
            break
          rescue AlreadyShotError
            comp_row, comp_col = computer_targets.pop
          end
        end

        coord_str = "#{Board::LETTERS[comp_col]}#{comp_row + 1}"
        print "Комп'ютер стріляє у #{coord_str}: "
        handle_shot_message("Комп'ютер", comp_result)

        if player_board.all_ships_sunk?
          display_boards(player_board, computer_board)
          puts "\n💀 ПОРАЗКА! Комп'ютер знищив усі ваші кораблі."
          @stats[:losses] += 1
          break
        end
      end
    end

    def parse_coordinates(input)
      raise InvalidCoordinateError, 'Порожній ввід! Введіть координату (наприклад, A1).' if input.nil? || input.empty?

      match = input.upcase.match(/\A([A-J])(10|[1-9])\z/)
      raise InvalidCoordinateError, 'Некоректний формат! Використовуйте літеру A-J та число 1-10 (наприклад, C4).' unless match

      col = Board::LETTERS.index(match[1])
      row = match[2].to_i - 1
      [row, col]
    end

    def handle_shot_message(actor, result)
      case result
      when :miss then puts 'Промах!'
      when :hit  then puts 'Влучання! Корабель поранено!'
      when :sunk then puts '💥 Корабель знищено!'
      end
    end

    def display_boards(player_board, computer_board)
      header = '    ' + Board::LETTERS.join(' ')
      puts "\n#{header}          #{header}"
      puts "   +--------------------+         +--------------------+"
      Board::SIZE.times do |r|
        row_num = format('%2d', r + 1)
        p_row = player_board.render_row(r, hide_ships: false)
        c_row = computer_board.render_row(r, hide_ships: true)
        puts "#{row_num} | #{p_row}|      #{row_num} | #{c_row}|"
      end
      puts "   +--------------------+         +--------------------+"
      puts "        Ваше поле                      Поле комп'ютера"
      puts "   Позначення: ■ — корабель, X — влучання, • — промах, . — невідомо"
    end

    def show_rules
      puts "\n--- ПРАВИЛА ГРИ «МОРСЬКИЙ БІЙ» ---"
      puts "• Поле має розмір 10×10 (стовпці A–J, рядки 1–10)."
      puts "• У кожного гравця є 10 кораблів: 1×4, 2×3, 3×2 та 4×1."
      puts "• Кораблі не торкаються один одного навіть по діагоналі."
      puts "• Гравці стріляють по черзі. Перемагає той, хто першим знищить усі кораблі суперника."
    end

    def show_stats
      puts "\n--- СТАТИСТИКА ІГОР ---"
      puts "Перемог: #{@stats[:wins]}"
      puts "Поразок: #{@stats[:losses]}"
      puts "Усього зіграно: #{@stats[:wins] + @stats[:losses]}"
    end
  end
end