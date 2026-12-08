require "set"
require "trixer/matrix"

module Trixer
  class Combinator

    attr_reader :matrix
    attr_reader :size
    attr_reader :objects

    class << self

      def combinations(adjacency_list:, objects: nil)
        objects ||= adjacency_list.keys
        matrix = Matrix.from_adjacency_list(adjacency_list: adjacency_list, objects: objects)
        Combinator.new(matrix: matrix, objects: objects).combinations
      end

    end

    def initialize(matrix:, objects: nil)
      @matrix = matrix.dup
      @objects = objects
      @size = @matrix.size
      @groups = {}
    end

    def combinations
      calculate if @groups.empty?
      res = []
      @groups.each do |group_size, sub_groups|
        sub_groups.each do |group|
          res << group.map { |i| @objects.nil? ? i : @objects[i] }
        end
      end
      res
    end
      
    def calculate
      Native.run("groups", neighbours).each_with_index do |groups, index|
        @groups[index + 2] = to_sets(groups)
      end
      @groups
    end

    def calculate_groups(group_size)
      previous_groups = @groups[group_size-1]
      return false if previous_groups.nil?
      groups = Native.run("expand", neighbours: neighbours, groups: previous_groups.map(&:to_a))
      @groups[group_size] = to_sets(groups)
      true
    end

    def groups_of_two
      to_sets(Native.run("pairs", neighbours))
    end

    private

    def neighbours
      matrix.map do |row|
        row.each_index.select { |index| row[index] == 1 }
      end
    end

    def to_sets(groups)
      Set.new(groups.map { |group| Set.new(group) })
    end
  end
end
