/** @file main.c Command line program; see shared/SPEC.md. */
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#include "dataset.h"
#include "regression.h"

static long long now_ns(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return now.tv_sec * 1000000000LL + now.tv_nsec;
}

static void print_result(const Dataset *data, const Model *model, const long long *times,
                         int repeats) {
    Metrics metrics = model_evaluate(model, data);
    printf("{\"rows\":%zu,\"features\":%zu,\"weights\":[", data->rows, data->features);
    for (size_t j = 0; j < model->features; j++) {
        printf("%s%.17g", j == 0 ? "" : ",", model->weights[j]);
    }
    printf("],\"bias\":%.17g,\"rmse\":%.17g,\"r2\":%.17g,\"train_ns\":[", model->bias,
           metrics.rmse, metrics.r2);
    for (int i = 0; i < repeats; i++) {
        printf("%s%lld", i == 0 ? "" : ",", times[i]);
    }
    puts("]}");
}

int main(int argc, char **argv) {
    if (argc < 2 || argc > 6) {
        fprintf(stderr, "usage: %s DATA.csv [EPOCHS] [LEARNING_RATE] [WARMUP] [REPEATS]\n", argv[0]);
        return 1;
    }
    int epochs = argc > 2 ? atoi(argv[2]) : 500;
    double learning_rate = argc > 3 ? strtod(argv[3], NULL) : 0.1;
    int warmup = argc > 4 ? atoi(argv[4]) : 0;
    int repeats = argc > 5 ? atoi(argv[5]) : 1;
    if (epochs < 0 || !(learning_rate > 0.0) || warmup < 0 || repeats < 1) {
        fputs("invalid option value\n", stderr);
        return 1;
    }

    Dataset data;
    char error[DATASET_ERROR_SIZE];
    if (dataset_load(argv[1], &data, error) != 0) {
        fprintf(stderr, "%s\n", error);
        return 1;
    }

    Model model = {0};
    long long *times = malloc((size_t)repeats * sizeof *times);
    int status = times == NULL ? -1 : 0;
    for (int i = -warmup; status == 0 && i < repeats; i++) {
        model_free(&model);
        long long start = now_ns();
        status = model_fit(&data, epochs, learning_rate, &model);
        long long elapsed = now_ns() - start;
        if (i >= 0) {
            times[i] = elapsed;
        }
    }
    if (status == 0) {
        print_result(&data, &model, times, repeats);
    } else {
        fputs("out of memory\n", stderr);
    }
    free(times);
    model_free(&model);
    dataset_free(&data);
    return status == 0 ? 0 : 1;
}
