#include "dataset.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/** Read a whole file as a string that the caller must free, or return NULL. */
static char *read_file(const char *path) {
    FILE *file = fopen(path, "rb");
    if (file == NULL) {
        return NULL;
    }
    char *text = NULL;
    if (fseek(file, 0, SEEK_END) == 0) {
        long size = ftell(file);
        if (size >= 0 && fseek(file, 0, SEEK_SET) == 0) {
            text = malloc((size_t)size + 1);
            if (text != NULL) {
                size_t read = fread(text, 1, (size_t)size, file);
                text[read] = '\0';
            }
        }
    }
    fclose(file);
    return text;
}

static size_t count_char(const char *text, char wanted) {
    size_t count = 0;
    for (; *text != '\0'; text++) {
        count += *text == wanted;
    }
    return count;
}

static int allocate(Dataset *data, size_t features, size_t capacity) {
    data->rows = 0;
    data->features = features;
    data->target = malloc(capacity * sizeof(double));
    data->columns = calloc(features, sizeof(double *));
    if (data->target == NULL || data->columns == NULL) {
        return -1;
    }
    for (size_t j = 0; j < features; j++) {
        data->columns[j] = malloc(capacity * sizeof(double));
        if (data->columns[j] == NULL) {
            return -1;
        }
    }
    return 0;
}

/** Parse one line into row `data->rows`. Return 0, or -1 if it is malformed. */
static int parse_row(char *line, Dataset *data) {
    char *cursor = line;
    for (size_t j = 0; j <= data->features; j++) {
        char *end;
        double value = strtod(cursor, &end);
        char expected = j < data->features ? ',' : '\0';
        if (end == cursor || *end != expected) {
            return -1;
        }
        double *column = j < data->features ? data->columns[j] : data->target;
        column[data->rows] = value;
        cursor = end + 1;
    }
    data->rows++;
    return 0;
}

int dataset_load(const char *path, Dataset *data, char error[DATASET_ERROR_SIZE]) {
    *data = (Dataset){0};
    char *text = read_file(path);
    if (text == NULL) {
        snprintf(error, DATASET_ERROR_SIZE, "cannot read %s", path);
        return -1;
    }

    size_t lines = count_char(text, '\n') + 1;
    char *position = NULL;
    char *header = strtok_r(text, "\r\n", &position);
    size_t features = header == NULL ? 0 : count_char(header, ',');
    int status = -1;
    if (features == 0) {
        snprintf(error, DATASET_ERROR_SIZE, "%s: expected at least two columns", path);
    } else if (allocate(data, features, lines) != 0) {
        snprintf(error, DATASET_ERROR_SIZE, "out of memory");
    } else {
        status = 0;
        char *line;
        while (status == 0 && (line = strtok_r(NULL, "\r\n", &position)) != NULL) {
            status = parse_row(line, data);
        }
        if (status != 0) {
            snprintf(error, DATASET_ERROR_SIZE, "%s: data row %zu is malformed", path,
                     data->rows + 1);
        } else if (data->rows == 0) {
            snprintf(error, DATASET_ERROR_SIZE, "%s: no data rows", path);
            status = -1;
        }
    }

    free(text);
    if (status != 0) {
        dataset_free(data);
    }
    return status;
}

void dataset_free(Dataset *data) {
    if (data->columns != NULL) {
        for (size_t j = 0; j < data->features; j++) {
            free(data->columns[j]);
        }
    }
    free(data->columns);
    free(data->target);
    *data = (Dataset){0};
}
