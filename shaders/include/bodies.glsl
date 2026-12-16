// The body that a layer draws.

// The body's sphere: its center in xyz and its radius in w. The radius is the
// planet's own; its rings and glow go farther.
uniform vec4 uBody;
// The body's spin axis, of length 1.
uniform vec3 uSpinAxis;
// How far the body draws from its center (rings and glow included) if that
// comes into the lensing sphere, else 0.
uniform float uReachInLensingRadius;
// The body's look. What each element holds depends on the look (see
// keplerLook and ringedLook).
const int lookSize = 11;
uniform vec4 uLook[lookSize];

// The element of a ringed look that holds the ring layout.
const int ringLayoutElement = 9;
