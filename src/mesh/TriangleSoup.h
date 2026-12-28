/*
 * TriangleSoup.h
 *
 * A trained triangle splat soup as a mesh: one vertex row per corner and
 * three consecutive face indices per splat, derived the way the rasterizer
 * derives them (docs/notes/triangle-splatting.md, "Export & mesh wiring").
 * The soup IS the mesh, so MeshExport.h's writers take it directly and the
 * volumetric stages have nothing to reconstruct.
 */
#ifndef SPIRULA_TRIANGLE_SOUP_H
#define SPIRULA_TRIANGLE_SOUP_H

#include "mesh/MeshExport.h"

#include <cstdint>

namespace meshing {

// Corners, faces, flat face normals and quantised vertex colours from the
// world rows: means/quat/scale -> map_opaque_triangle, dc + ch_coeffs ->
// the rasterizer's three vertex colours. Non-finite rows drop; `kept` counts.
MeshData triangle_soup_to_mesh(const float* means, const float* quats,
                               const float* scales, const float* dc,
                               const float* ch_coeffs, int64_t num,
                               int64_t* kept = nullptr);

}  // namespace meshing

#endif