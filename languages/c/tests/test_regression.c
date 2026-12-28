/** @file test_regression.c Tests; run from the languages/c folder. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#include "../src/dataset.h"
#include "../src/regression.h"

static int failures = 0;

#define CHECK(condition)                                                   \
    do {                                                                   \
        if (!(condition)) {                                                \
            fprintf(stderr, "%s:%d: %s\n", __FILE__, __LINE__, #condition); \
            failures++;                                                    \
        }                                                                  \
    } while (0)

static int close_to(double actual, double expected, double tolerance) {
    return fabs(actual - expected) <= tolerance * fmax(1.0, fabs(expected));
}

static void test_loads_shared_csv(void) {
    Dataset data;
    char error[DATASET_ERROR_SIZE];
    CHECK(dataset_load("../../shared/housing.csv", &data, error) == 0);
    CHECK(data.rows == 98 && data.features == 3);
    CHECK(data.columns[0][0] == 7420 && data.target[0] == 87930);
    CHECK(data.columns[2][97] == 1 && data.target[97] == 78653);
    dataset_free(&data);
}

static void test_reports_input_errors(void) {
    const char *invalid[] = {"", "a\n1\n", "a,y\n", "a,y\n1\n", "a,y\n1,2,3\n", "a,y\n1,x\n", "a,y\n,2\n"};
    Dataset data;
    char error[DATASET_ERROR_SIZE];
    CHECK(dataset_load("no_such_file.csv", &data, error) != 0);
    for (size_t i = 0; i < sizeof invalid / sizeof *invalid; i++) {
        char path[] = "/tmp/regress_c_XXXXXX";
        int descriptor = mkstemp(path);
        CHECK(descriptor >= 0);
        FILE *file = fdopen(descriptor, "w");
        fputs(invalid[i], file);
        fclose(file);
        CHECK(dataset_load(path, &data, error) != 0);
        remove(path);
    }
}

static void test_recovers_exact_coefficients(void) {
    double a[] = {100, 200, 300, 400, 500, 600};
    double b[] = {1, 3, 2, 5, 4, 6};
    double y[6];
    for (int i = 0; i < 6; i++) {
        y[i] = 2 * a[i] - 3 * b[i] + 5;
    }
    Dataset data = {6, 2, (double *[]){a, b}, y};
    Model model;
    CHECK(model_fit(&data, 5000, 0.1, &model) == 0);
    CHECK(close_to(model.weights[0], 2, 1e-6));
    CHECK(close_to(model.weights[1], -3, 1e-4));
    CHECK(close_to(model.bias, 5, 1e-4));
    model_free(&model);
}

static void test_constant_feature_gets_no_weight(void) {
    double x[] = {5, 5, 5};
    double y[] = {1, 2, 3};
    Dataset data = {3, 1, (double *[]){x}, y};
    Model model;
    CHECK(model_fit(&data, 10, 0.1, &model) == 0);
    CHECK(model.weights[0] == 0 && model.bias == 2);
    model_free(&model);
}

static void test_matches_expected_results(void) {
    Dataset data;
    Model model;
    char error[DATASET_ERROR_SIZE];
    CHECK(dataset_load("../../shared/housing.csv", &data, error) == 0);
    CHECK(model_fit(&data, 500, 0.1, &model) == 0);
    CHECK(close_to(model.weights[0], 9.924387664833544, 1e-9));
    CHECK(close_to(model.weights[1], -228.53901115066864, 1e-9));
    CHECK(close_to(model.weights[2], 179.89452579813727, 1e-9));
    CHECK(close_to(model.bias, 13645.318609406651, 1e-9));
    CHECK(close_to(model_evaluate(&model, &data).r2, 0.995940, 1e-6));
    model_free(&model);
    dataset_free(&data);
}

int main(void) {
    test_loads_shared_csv();
    test_reports_input_errors();
    test_recovers_exact_coefficients();
    test_constant_feature_gets_no_weight();
    test_matches_expected_results();
    puts(failures == 0 ? "5 tests passed" : "tests FAILED");
    return failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
