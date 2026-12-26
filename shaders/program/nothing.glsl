// program/nothing.glsl: the game's own sky and clouds: the pack draws those itself.
#ifdef VSH
void main() { gl_Position = vec4(-10.0, -10.0, -10.0, 1.0); }
#endif
#ifdef FSH
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;
void main() { discard; }
#endif
