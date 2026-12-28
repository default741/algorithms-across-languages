# A table of features and one target, stored by column.
struct Dataset
  # Raised if a file is missing or malformed.
  class Error < Exception
  end

  # One array per feature.
  getter columns : Array(Array(Float64))
  getter target : Array(Float64)

  def initialize(@columns, @target)
  end

  # Loads a CSV file whose last column is the target.
  def self.load(path : String) : self
    parse(File.read(path))
  rescue error : IO::Error
    raise Error.new("cannot read #{path}")
  end

  # Parses CSV text whose last column is the target.
  def self.parse(text : String) : self
    lines = text.each_line
    header = lines.next
    features = header.is_a?(String) ? header.count(',') : 0
    raise Error.new("expected at least two columns") if features == 0

    # The target is kept as the last column until parsing is done.
    columns = Array.new(features + 1) { [] of Float64 }
    lines.each do |line|
      next if line.empty?
      append_row(columns, line)
    end
    raise Error.new("no data rows") if columns.last.empty?
    new(columns[0, features], columns.last)
  end

  def rows : Int32
    target.size
  end

  def features : Int32
    columns.size
  end

  private def self.append_row(columns, line)
    row = columns.last.size + 1
    count = 0
    line.split(',') do |field|
      value = field.to_f64?
      raise Error.new("data row #{row} is malformed") if value.nil? || count == columns.size
      columns[count] << value
      count += 1
    end
    raise Error.new("data row #{row} is malformed") if count != columns.size
  end
end
