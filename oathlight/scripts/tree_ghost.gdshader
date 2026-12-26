#define LOOK 4
#define GHOST
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// Alter Wald: dieselben Pflanzen noch einmal, durchscheinend, wo ein Trupp dahinter steht.
// Jeder Bildpunkt wird nur einmal gefaerbt, sonst wuerden sich die Schichten zu einer dichten Krone addieren.
stencil_mode read, write, compare_not_equal, 2;
#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/gust.gdshaderinc"
global uniform float rich;
varying vec2 at;
varying float tall;
#include "res://scripts/look_plant.gdshaderinc"
