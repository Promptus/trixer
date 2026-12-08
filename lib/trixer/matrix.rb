require "trixer/native"

module Trixer
  class Matrix

    class << self

      def from_adjacency_list(adjacency_list:, objects:)
        links = objects.map do |object|
          neighbours = []
          adjacency_list[object].each do |linked_object|
            index = objects.index(linked_object)
            neighbours << index if index
          end
          neighbours
        end
        Native.run("matrix", links)
      end

    end

  end
end
