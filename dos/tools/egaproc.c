#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define STB_IMAGE_PNG_ONLY
#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"

uint8_t img[64000], outbuf[0x8000];

int cga_map(uint8_t *rgba);
void pcjr_convert(void);
void ega_convert(void);
void save_buffer(const char *path, const char *suffix, size_t outsize);

int
main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Usage:\n\t\%s <image>\n", argc > 0 ? argv[0] : "cgaproc");
        return 1;
    }

    int w, h, n;
    uint8_t *data = stbi_load(argv[1], &w, &h, &n, 4);
    if (!data) {
        fprintf(stderr, "%s: %s\n", argv[1], stbi_failure_reason());
        return 1;
    }

    if (w != 320 || h != 200) {
        fprintf(stderr, "%s: must be 320x200 (was %dx%d)\n", argv[1], w, h);
        stbi_image_free(data);
        return 1;
    }

    if (!cga_map(data)) {
        fprintf(stderr, "%s: Not a CGA-paletted image\n", argv[1]);
        stbi_image_free(data);
        return 1;
    }
    stbi_image_free(data);

    pcjr_convert();
    save_buffer(argv[1], "_jr.bin", 32000);
    ega_convert();
    save_buffer(argv[1], "_ega.bin", 32000);
    return 0;
}

int
cga_map(uint8_t *rgba)
{
    int result = 1;
    uint32_t cga[16] = {
        0x000000, 0x0000aa, 0x00aa00, 0x00aaaa,
        0xaa0000, 0xaa00aa, 0xaa5500, 0xaaaaaa,
        0x555555, 0x5555ff, 0x55ff55, 0x55ffff,
        0xff5555, 0xff55ff, 0xffff55, 0xffffff
    };
    for (int i = 0; i < 64000; ++i) {
        int j;
        uint32_t r = (uint32_t)(*rgba++);
        uint32_t g = (uint32_t)(*rgba++);
        uint32_t b = (uint32_t)(*rgba++);
        uint32_t c = (r << 16) | (g << 8) | b;
        rgba++; /* skip alpha */
        for (j = 0; j < 16; ++j) {
            if (cga[j] == c) {
                img[i] = j;
                break;
            }
        }
        if (j == 16) {
            fprintf(stderr, "Unknown color at (%d, %d): %08x\n", i % 320, i / 320, c);
            result = 0;
            img[i] = 0;
        }
    }
    return result;
}

void
pcjr_convert(void)
{
    uint8_t *out = outbuf;
    for (int block = 0; block < 4; ++block) {
        for (int y = block; y < 200; y += 4) {
            int i = y * 320;
            for (int x = 0; x < 320; x += 2) {
                *out++ = (img[i] << 4) | (img[i+1]);
                i += 2;
            }
        }
    }
}

void
ega_convert(void)
{
    uint8_t *out = outbuf;
    for (int j = 0; j < 64000; j += 8) {
        uint8_t b = 0, g = 0, r = 0, i = 0;
        uint8_t c = img[i];
        for (int bit = 0; bit < 8; ++bit) {
            b = (b << 1) | ((img[j+bit] & 1) ? 1 : 0);
            g = (g << 1) | ((img[j+bit] & 2) ? 1 : 0);
            r = (r << 1) | ((img[j+bit] & 4) ? 1 : 0);
            i = (i << 1) | ((img[j+bit] & 8) ? 1 : 0);
        }
        out[0] = b;
        out[8000] = g;
        out[16000] = r;
        out[24000] = i;
        ++out;
    }
}

void save_buffer(const char *path, const char *suffix, size_t outsize)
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
    for (size_t j = 0; j < outsize; ++j) {
        fputc((int)outbuf[j], f);
    }
    fclose(f);
}
