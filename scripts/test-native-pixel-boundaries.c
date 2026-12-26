#include "WandPixels.h"
#include "DitherPixels.h"
#include "AdjustPixels.h"
#include <assert.h>
#include <stdint.h>
#include <string.h>

int main(void) {
    uint8_t rgba[] = { 128, 64, 32, 255, 128, 64, 32, 255 };
    uint8_t original[sizeof rgba], mask[2] = { 0, 0 };
    memcpy(original, rgba, sizeof rgba);
    // A huge radius must saturate at the image edges, not wrap below the seed.
    assert(wand_mask(rgba, 2, 1, 8, 1, 0, SIZE_MAX, 0, 0, mask) == 2);
    assert(mask[0] == 255 && mask[1] == 255);
    assert(wand_mask(rgba, 2, 1, 7, 1, 0, 0, 0, 0, mask) == -1);
    assert(wand_mask(rgba, SIZE_MAX, 2, SIZE_MAX, 0, 0, 0, 0, 0, mask) == -1);

    DitherParams params = { .style = DITHER_DOTS, .levels = 2, .diffusion = 1,
        .cell = 2, .dark = { 0, 0, 0 }, .light = { 255, 255, 255 } };
    assert(dither_apply(rgba, 2, 1, 7, &params) == 0);
    assert(dither_apply(rgba, SIZE_MAX, 2, SIZE_MAX, &params) == 0);
    assert(memcmp(rgba, original, sizeof rgba) == 0);
    for (int colors = 0; colors <= 1; colors++) {
        memcpy(rgba, original, sizeof rgba);
        params.originalColors = colors;
        assert(dither_apply(rgba, 2, 1, 8, &params) == 1);
        assert(rgba[3] == 255 && rgba[7] == 255);
    }

    memcpy(rgba, original, sizeof rgba);
    adjust_camera_raw_detail(rgba, 2, 1, 7, 0, 1, 0, 0, 0, 0, 0, 75, 50, 50, 1);
    adjust_camera_raw_detail(rgba, SIZE_MAX, 2, SIZE_MAX, 0, 1, 0, 0, 0, 0, 0, 75, 50, 50, 1);
    assert(memcmp(rgba, original, sizeof rgba) == 0);
    // Uniform color should stay stable; alpha remains untouched even at the tiny edge.
    adjust_camera_raw_detail(rgba, 2, 1, 8, 0, 1, 0, 0, 0, 0, 0, 75, 50, 50, 1);
    assert(memcmp(rgba, original, sizeof rgba) == 0);
    return 0;
}
