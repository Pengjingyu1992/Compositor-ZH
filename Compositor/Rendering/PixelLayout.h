#ifndef PixelLayout_h
#define PixelLayout_h
#include <stddef.h>
#include <stdint.h>

// Validate RGBA8 geometry before computing pixel counts or allocating scratch planes.
// The caller remains responsible for supplying buffers of the stated lengths.
static inline int rgba8_layout(size_t width, size_t height, size_t stride,
                               size_t scratch_bytes_per_pixel, size_t *count) {
    if (!width || !height || width > SIZE_MAX / 4 || stride < width * 4 ||
        height > SIZE_MAX / stride || height > SIZE_MAX / width) return 0;
    size_t pixels = width * height;
    if (scratch_bytes_per_pixel && pixels > SIZE_MAX / scratch_bytes_per_pixel) return 0;
    *count = pixels;
    return 1;
}
#endif
