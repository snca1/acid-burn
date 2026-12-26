// lib/pass.glsl: the start of every pass that draws over the whole picture.
#ifdef VSH
out vec2 uv;
void main() { gl_Position = ftransform(); uv = gl_MultiTexCoord0.xy; }
#endif
#ifdef FSH
in vec2 uv;
#endif
