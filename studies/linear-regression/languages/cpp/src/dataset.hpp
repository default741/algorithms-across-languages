/// @file dataset.hpp Numeric CSV data, stored by column.
#pragma once

#include <cstddef>
#include <filesystem>
#include <vector>

/// A table of features and one target.
struct Dataset {
    std::vector<std::vector<double>> columns; ///< one vector per feature
    std::vector<double> target;

    [[nodiscard]] std::size_t rows() const { return target.size(); }
    [[nodiscard]] std::size_t features() const { return columns.size(); }
};

/// Load a CSV file whose last column is the target.
/// @throws std::runtime_error if the file is missing or malformed.
[[nodiscard]] Dataset load_dataset(const std::filesystem::path &path);
