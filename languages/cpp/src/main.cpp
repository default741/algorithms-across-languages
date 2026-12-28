/// @file main.cpp Command line program; see shared/SPEC.md.
#include <chrono>
#include <exception>
#include <iostream>
#include <print>
#include <stdexcept>
#include <string>
#include <vector>

#include "dataset.hpp"
#include "regression.hpp"

namespace {

template <typename T> std::string join(const std::vector<T> &values) {
    std::string text;
    for (const auto &value : values) {
        text += std::format("{}{}", text.empty() ? "" : ",", value);
    }
    return text;
}

void run(const std::vector<std::string> &args) {
    const int epochs = args.size() > 1 ? std::stoi(args[1]) : 500;
    const double learning_rate = args.size() > 2 ? std::stod(args[2]) : 0.1;
    const int warmup = args.size() > 3 ? std::stoi(args[3]) : 0;
    const int repeats = args.size() > 4 ? std::stoi(args[4]) : 1;
    if (epochs < 0 || !(learning_rate > 0.0) || warmup < 0 || repeats < 1) {
        throw std::invalid_argument("invalid option value");
    }

    const Dataset data = load_dataset(args[0]);
    Model model;
    std::vector<long long> times;
    for (int i = -warmup; i < repeats; ++i) {
        const auto start = std::chrono::steady_clock::now();
        model = Model::fit(data, epochs, learning_rate);
        const auto elapsed = std::chrono::steady_clock::now() - start;
        if (i >= 0) {
            times.push_back(std::chrono::nanoseconds{elapsed}.count());
        }
    }

    const auto [rmse, r2] = model.evaluate(data);
    // "{}" prints the shortest text that reads back as the same double.
    std::println(R"({{"rows":{},"features":{},"weights":[{}],"bias":{},"rmse":{},"r2":{},"train_ns":[{}]}})",
                 data.rows(), data.features(), join(model.weights), model.bias, rmse, r2, join(times));
}

} // namespace

int main(int argc, char **argv) {
    const std::vector<std::string> args(argv + 1, argv + argc);
    if (args.empty() || args.size() > 5) {
        std::println(stderr, "usage: {} DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]", argv[0]);
        return 1;
    }
    try {
        run(args);
    } catch (const std::exception &error) {
        std::println(stderr, "{}", error.what());
        return 1;
    }
}
