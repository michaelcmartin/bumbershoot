#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define STB_IMAGE_PNG_ONLY
#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"

uint8_t img[307200];
uint8_t palette[768];

int palettize(uint8_t *rgba);
void save_buffer(const char *path, const char *suffix);

int
main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Usage:\n\t\%s <image>\n", argc > 0 ? argv[0] : "svgaproc");
        return 1;
    }

    int w, h, n;
    uint8_t *data = stbi_load(argv[1], &w, &h, &n, 4);
    if (!data) {
        fprintf(stderr, "%s: %s\n", argv[1], stbi_failure_reason());
        return 1;
    }

    if (w != 640 || h != 480) {
        fprintf(stderr, "%s: must be 640x480 (was %dx%d)\n", argv[1], w, h);
        stbi_image_free(data);
        return 1;
    }

    if (!palettize(data)) {
        fprintf(stderr, "%s: Too many colors\n", argv[1]);
        stbi_image_free(data);
        return 1;
    }
    stbi_image_free(data);

    save_buffer(argv[1], ".bin");
    return 0;
}

int
palettize(uint8_t *rgba)
{
    int nCols = 1;
    int nPixels = 640 * 480;
    for (int i = 0; i < 768; ++i) palette[i] = 0;
    for (int i = 0; i < nPixels; ++i) {
        int j;
        uint8_t r = *rgba++;
        uint8_t g = *rgba++;
        uint8_t b = *rgba++;
        rgba++; /* skip alpha */
        for (j = 0; j < nCols; ++j) {
            if (r == palette[j*3] && g == palette[j*3+1] && b == palette[j*3+2]) {
                img[i] = j;
                break;
            }
        }
        if (j == nCols) {
            if (nCols == 256) {
                fprintf(stderr, "Too many colors in image\n");
                return 0;
            }
            palette[j*3] = r;
            palette[j*3+1] = g;
            palette[j*3+2] = b;
            nCols++;
        }
    }
    return 1;
}

void save_buffer(const char *path, const char *suffix)
{
    char outpath[FILENAME_MAX];
    int i, dot_index = -1;
    int suffix_len = strlen(suffix);
    /* Find last dot in path, or end of string if no dot */
    for (i = 0; path[i]; ++i) {
        if (path[i] == '.') {
            dot_index = i;
        }
    }
    if (dot_index < 0) {
        dot_index = i;
    }
    /* Truncate harder if the suffix won't fit */
    if (dot_index + suffix_len >= FILENAME_MAX) {
        dot_index = FILENAME_MAX - 1 - suffix_len;
    }
    if (dot_index < 0) {
        /* Wat */
        return;
    }
    for (i = 0; i < dot_index; ++i) {
        outpath[i] = path[i];
    }
    for (; *suffix; ++i, ++suffix) {
        outpath[i] = *suffix;
    }
    outpath[i] = 0;
    printf("Writing %s\n", outpath);
    FILE *f = fopen(outpath, "wb");
    if (!f) return;
    for (size_t j = 0; j < 768; ++j) {
        fputc((int)palette[j], f);
    }
    for (size_t j = 0; j < 640*480; ++j) {
        fputc((int)img[j], f);
    }
    fclose(f);
}
