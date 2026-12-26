require_relative 'ship'
require_relative 'errors'

module Battleship
  class Board
    SIZE = 10
    SHIP_SIZES = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1].freeze
    LETTERS = ('A'..'J').to_a.freeze

    attr_reader :ships

    def initialize
      @grid = Array.new(SIZE) { Array.new(SIZE, :empty) }
      @ships = []
      place_all_ships
    end

    def shoot(row, col)
      cell = @grid[row][col]
      raise AlreadyShotError, 'Ви вже стріляли у цю клітинку!' if %i[hit miss].include?(cell)

      if cell == :ship
        @grid[row][col] = :hit
        ship = find_ship_at([row, col])
        ship.register_hit([row, col])
        if ship.sunk?
          mark_surrounding_misses(ship)
          return :sunk
        end
        :hit
      else
        @grid[row][col] = :miss
        :miss
      end
    end

    def all_ships_sunk?
      @ships.all?(&:sunk?)
    end

    def render_row(row_idx, hide_ships: false)
      @grid[row_idx].map do |cell|
        case cell
        when :empty then '.'
        when :ship  then hide_ships ? '.' : '■'
        when :hit   then 'X'
        when :miss  then '•'
        end
      end.join(' ')
    end

    private

    def place_all_ships
      SHIP_SIZES.each do |size|
        placed = false
        attempts = 0
        until placed
          attempts += 1
          if attempts > 500
            # Скидання поля у рідкісному випадку тупикової розстановки
            @grid = Array.new(SIZE) { Array.new(SIZE, :empty) }
            @ships.clear
            return place_all_ships
          end

          horizontal = [true, false].sample
          row = rand(SIZE)
          col = rand(SIZE)
          coords = generate_coordinates(row, col, size, horizontal)

          if valid_placement?(coords)
            coords.each { |r, c| @grid[r][c] = :ship }
            @ships << Ship.new(size, coords)
            placed = true
          end
        end
      end
    end

    def generate_coordinates(row, col, size, horizontal)
      Array.new(size) do |i|
        horizontal ? [row, col + i] : [row + i, col]
      end
    end

    def valid_placement?(coords)
      coords.all? do |r, c|
        r.between?(0, SIZE - 1) && c.between?(0, SIZE - 1) && no_neighbors?(r, c)
      end
    end

    def no_neighbors?(row, col)
      ((row - 1)..(row + 1)).each do |r|
        ((col - 1)..(col + 1)).each do |c|
          next unless r.between?(0, SIZE - 1) && c.between?(0, SIZE - 1)
          return false if @grid[r][c] == :ship
        end
      end
      true
    end

    def find_ship_at(coord)
      @ships.find { |ship| ship.hit?(coord) }
    end

    # Автоматично позначаємо промахи навколо знищеного корабля
    def mark_surrounding_misses(ship)
      ship.coordinates.each do |row, col|
        ((row - 1)..(row + 1)).each do |r|
          ((col - 1)..(col + 1)).each do |c|
            next unless r.between?(0, SIZE - 1) && c.between?(0, SIZE - 1)
            @grid[r][c] = :miss if @grid[r][c] == :empty
          end
        end
      end
    end
  end
end