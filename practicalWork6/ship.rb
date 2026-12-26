module Battleship
  class Ship
    attr_reader :size, :coordinates, :hits

    def initialize(size, coordinates)
      @size = size
      @coordinates = coordinates
      @hits = []
    end

    def hit?(coord)
      @coordinates.include?(coord)
    end

    def register_hit(coord)
      @hits << coord unless @hits.include?(coord)
    end

    def sunk?
      @hits.size == @size
    end
  end
end