/** @file dataset.h Numeric CSV data, stored by column. */
#ifndef DATASET_H
#define DATASET_H

#include <stddef.h>

/** A table of features and one target. Release it with dataset_free(). */
typedef struct {
    size_t rows;
    size_t features;
    double **columns; /**< `features` arrays of `rows` values each */
    double *target;   /**< `rows` values */
} Dataset;

/** Size of the buffer that receives error messages. */
enum { DATASET_ERROR_SIZE = 256 };

/**
 * Load a CSV file whose last column is the target.
 *
 * @return 0 on success. On failure, -1, and `error` describes the problem.
 */
int dataset_load(const char *path, Dataset *data, char error[DATASET_ERROR_SIZE]);

/** Release all memory held by a dataset. */
void dataset_free(Dataset *data);

#endif
