# frozen_string_literal: true

module Regress
  # Raised if a file is missing or malformed.
  class DatasetError < StandardError; end

  # A table of features and one target, stored by column.
  Dataset = Data.define(:columns, :target) do
    # Loads a CSV file whose last column is the target.
    def self.load(path)
      parse(File.read(path))
    rescue SystemCallError
      raise DatasetError, "cannot read #{path}"
    end

    # Parses CSV text whose last column is the target.
    def self.parse(text)
      header, *lines = text.lines(chomp: true)
      width = header.to_s.count(',') + 1
      raise DatasetError, 'expected at least two columns' if width < 2

      rows = lines.reject(&:empty?).each_with_index.map { |line, i| parse_row(line, width, i + 1) }
      raise DatasetError, 'no data rows' if rows.empty?

      *columns, target = rows.transpose
      new(columns:, target:)
    end

    def self.parse_row(line, width, number)
      row = line.split(',', -1).map { |field| Float(field) }
      raise ArgumentError unless row.size == width

      row
    rescue ArgumentError
      raise DatasetError, "data row #{number} is malformed"
    end
    private_class_method :parse_row

    def rows = target.size
    def features = columns.size
  end
end
