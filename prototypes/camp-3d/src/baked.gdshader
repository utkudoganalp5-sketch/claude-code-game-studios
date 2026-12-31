shader_type spatial;
render_mode unshaded, cull_disabled;
// Everything that stands still. The sun's reach is baked into the colour's alpha; what the surface does
// with the light is worked out per pixel, so that stone has pits, layers and edges the low sun catches.
#include "res://src/baked.gdshaderinc"
