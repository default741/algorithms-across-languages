#include "dataset.hpp"

#include <algorithm>
#include <charconv>
#include <format>
#include <fstream>
#include <stdexcept>
#include <string>
#include <string_view>

namespace {

/// Append one line to the dataset. Return false if the line is malformed.
bool parse_row(std::string_view line, Dataset &data) {
    const char *cursor = line.data();
    const char *const end = cursor + line.size();
    for (std::size_t j = 0; j <= data.features(); ++j) {
        const bool is_target = j == data.features();
        double value{};
        const auto [next, error] = std::from_chars(cursor, end, value);
        if (error != std::errc{} || (is_target ? next != end : next == end || *next != ',')) {
            return false;
        }
        (is_target ? data.target : data.columns[j]).push_back(value);
        cursor = next + 1;
    }
    return true;
}

} // namespace

Dataset load_dataset(const std::filesystem::path &path) {
    std::ifstream file{path};
    if (!file) {
        throw std::runtime_error(std::format("cannot read {}", path.string()));
    }

    std::string line;
    std::getline(file, line);
    Dataset data;
    data.columns.resize(static_cast<std::size_t>(std::ranges::count(line, ',')));
    if (data.columns.empty()) {
        throw std::runtime_error(std::format("{}: expected at least two columns", path.string()));
    }

    while (std::getline(file, line)) {
        if (line.ends_with('\r')) {
            line.pop_back();
        }
        if (!line.empty() && !parse_row(line, data)) {
            throw std::runtime_error(
                std::format("{}: data row {} is malformed", path.string(), data.rows() + 1));
        }
    }
    if (data.target.empty()) {
        throw std::runtime_error(std::format("{}: no data rows", path.string()));
    }
    return data;
}
