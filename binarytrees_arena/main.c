#define _POSIX_C_SOURCE 200809L
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

typedef struct {
    int32_t item;
    int32_t left;
    int32_t right;
} node_t;

typedef struct {
    node_t *nodes;
    int32_t used;
    int32_t capacity;
} arena_t;

static node_t *node_at(const arena_t *arena, int32_t index) {
    if ((uint32_t) index >= (uint32_t) arena->capacity) {
        abort();
    }
    return &arena->nodes[index];
}

static int32_t build_tree(arena_t *arena, int32_t item, int32_t depth) {
    int32_t index = arena->used++;
    *node_at(arena, index) = (node_t) {.item = item, .left = -1, .right = -1};
    if (depth > 0) {
        int32_t shift = INT32_C(1) << (depth - 1);
        int32_t left = build_tree(arena, item - shift, depth - 1);
        int32_t right = build_tree(arena, item + shift, depth - 1);
        node_t *node = node_at(arena, index);
        node->left = left;
        node->right = right;
    }
    return index;
}

static uint32_t tree_sum(const arena_t *arena, int32_t index) {
    node_t node = *node_at(arena, index);
    uint32_t total = (uint32_t) node.item + 1;
    if (node.left >= 0) {
        total += tree_sum(arena, node.left);
    }
    if (node.right >= 0) {
        total += tree_sum(arena, node.right);
    }
    return total;
}

static uint32_t run(arena_t *arena, int32_t depth, int iterations) {
    uint32_t checksum = 0;
    for (int i = 0; i < iterations; ++i) {
        arena->used = 0;
        int32_t root = build_tree(arena, 0, depth);
        checksum += tree_sum(arena, root);
    }
    return checksum;
}

static int64_t monotonic_ns(void) {
    struct timespec stamp;
    if (clock_gettime(CLOCK_MONOTONIC, &stamp) != 0) {
        perror("clock_gettime");
        exit(EXIT_FAILURE);
    }
    return (int64_t) stamp.tv_sec * INT64_C(1000000000) + stamp.tv_nsec;
}

int main(void) {
    int smoke = getenv("LANGARENA_SMOKE") != NULL;
    int32_t depth = smoke ? 4 : 20;
    int iterations = smoke ? 3 : 30;
    int warmup = smoke ? 1 : 6;
    int32_t capacity = (INT32_C(1) << (depth + 1)) - 1;
    arena_t arena = {.nodes = calloc((size_t) capacity, sizeof(node_t)), .used = 0, .capacity = capacity};
    if (!arena.nodes) {
        perror("calloc");
        return EXIT_FAILURE;
    }

    uint32_t checksum = run(&arena, depth, warmup);
    int64_t start = monotonic_ns();
    checksum += run(&arena, depth, iterations);
    int64_t elapsed = monotonic_ns() - start;
    printf("%" PRIu32 " %" PRId64 "\n", checksum, elapsed);
    free(arena.nodes);
    return EXIT_SUCCESS;
}
