/// @file test_regression.cpp Tests; run from the languages/cpp folder.
#include <cmath>
#include <filesystem>
#include <fstream>
#include <print>
#include <source_location>
#include <stdexcept>
#include <string_view>

#include "../src/dataset.hpp"
#include "../src/regression.hpp"

namespace {

int failures = 0;

void check(bool condition, std::source_location where = std::source_location::current()) {
    if (!condition) {
        std::println(stderr, "{}:{}: failed in {}", where.file_name(), where.line(),
                     where.function_name());
        ++failures;
    }
}

bool close_to(double actual, double expected, double tolerance) {
    return std::abs(actual - expected) <= tolerance * std::max(1.0, std::abs(expected));
}

bool is_rejected(const std::filesystem::path &path) {
    try {
        static_cast<void>(load_dataset(path));
        return false;
    } catch (const std::runtime_error &) {
        return true;
    }
}

void loads_shared_csv() {
    const Dataset data = load_dataset("../../shared/housing.csv");
    check(data.rows() == 98 && data.features() == 3);
    check(data.columns[0].front() == 7420 && data.target.front() == 87930);
    check(data.columns[2].back() == 1 && data.target.back() == 78653);
}

void reports_input_errors() {
    check(is_rejected("no_such_file.csv"));
    const auto path = std::filesystem::temp_directory_path() / "regress_cpp_test.csv";
    for (std::string_view text :
         {"", "a\n1\n", "a,y\n", "a,y\n1\n", "a,y\n1,2,3\n", "a,y\n1,x\n", "a,y\n,2\n"}) {
        std::ofstream{path} << text;
        check(is_rejected(path));
    }
    std::filesystem::remove(path);
}

void recovers_exact_coefficients() {
    Dataset data{.columns = {{100, 200, 300, 400, 500, 600}, {1, 3, 2, 5, 4, 6}}, .target = {}};
    for (std::size_t i = 0; i < 6; ++i) {
        data.target.push_back(2 * data.columns[0][i] - 3 * data.columns[1][i] + 5);
    }
    const Model model = Model::fit(data, 5000, 0.1);
    check(close_to(model.weights[0], 2, 1e-6));
    check(close_to(model.weights[1], -3, 1e-4));
    check(close_to(model.bias, 5, 1e-4));
}

void constant_feature_gets_no_weight() {
    const Model model = Model::fit({.columns = {{5, 5, 5}}, .target = {1, 2, 3}}, 10, 0.1);
    check(model.weights[0] == 0 && model.bias == 2);
}

void matches_expected_results() {
    const Dataset data = load_dataset("../../shared/housing.csv");
    const Model model = Model::fit(data, 500, 0.1);
    check(close_to(model.weights[0], 9.924387664833544, 1e-9));
    check(close_to(model.weights[1], -228.53901115066864, 1e-9));
    check(close_to(model.weights[2], 179.89452579813727, 1e-9));
    check(close_to(model.bias, 13645.318609406651, 1e-9));
    check(close_to(model.evaluate(data).r2, 0.995940, 1e-6));
}

} // namespace

int main() {
    loads_shared_csv();
    reports_input_errors();
    recovers_exact_coefficients();
    constant_feature_gets_no_weight();
    matches_expected_results();
    std::println("{}", failures == 0 ? "5 tests passed" : "tests FAILED");
    return failures == 0 ? 0 : 1;
}
