// The bodies, for scene.frag. The number at the end of a uniform's name is the
// body's slot.

// Each body's sphere: its center in xyz and its radius in w. A radius of 0
// leaves the slot empty. The radius is the planet's own; its rings and glow
// go farther.
uniform vec4 uBody0;
uniform vec4 uBody1;
uniform vec4 uBody2;
uniform vec4 uBody3;
// Each body's spin axis in xyz, of length 1, and the kind of its look in w:
// flatKind, ringedKind or keplerKind.
uniform vec4 uSlot0;
uniform vec4 uSlot1;
uniform vec4 uSlot2;
uniform vec4 uSlot3;
// For each slot, how far its body draws from its center (rings and glow
// included) if that comes into the lensing sphere, else 0.
uniform vec4 uBodiesInLensingRadius;
// Each body's look. What each element holds depends on the kind (see
// shadeBody).
const int lookSize = 11;
uniform vec4 uLook0[lookSize];
uniform vec4 uLook1[lookSize];
uniform vec4 uLook2[lookSize];
uniform vec4 uLook3[lookSize];

const float flatKind = 0.0;
const float ringedKind = 1.0;
const float keplerKind = 2.0;

// The element of a ringed look that holds the ring layout.
const int ringLayoutElement = 9;
