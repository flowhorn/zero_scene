# Fur in the park demo

The [puppy](PARK.md) is a test of short fur on a moving animal. Its coat
grows on one continuous skinned mesh. The eyelids are separate shapes, so
they do not blend into the face. That is a modelling issue. Adding more
strands will do little to change the silhouette in a side view.

## What the coat needs

**Stable roots and consistent flow.** [Epic's interpolation notes](https://dev.epicgames.com/documentation/en-us/unreal-engine/groom-interpolation-in-unreal-engine)
describe combining skin-triangle motion with guide orientation. The
[Houdini Hair Generate documentation](https://www.sidefx.com/docs/houdini/nodes/sop/hairgen.html)
discusses weighting by distance and skin primitive. Here, triangle weights
carry root translation. The interpolated normal and comb carry orientation.
We blend sparse guide controls once in the rest pose, so turning the head
cannot pull the chest hair towards the muzzle. Each region has its own
guides, and strands near a border mix both results. On a folded mesh, nearby
points in 3D may be far apart along the skin. Clumps therefore use distances
along the surface. Guides still use straight distances within a region.

**Different scale and texture across the body.** In this
[dog portrait study](https://80.lv/articles/realistic-dog-portrait-experimenting-with-real-time-fur),
the artist compares close-up hair samples and uses different lengths
around the face and neck. Our golden puppy is stylized. The lengths are
artistic choices. Underfur is shorter, less glossy and more crimped on
the torso, ruff, haunches and tail. The muzzle has only short surface
hairs and separate whiskers. [SideFX's clumping controls](https://www.sidefx.com/docs/houdini/nodes/sop/hairclump.html)
illustrate why individual length differences should survive grouping.
Our approximation draws tips towards a shared vertex about 16 mm from the
next, limits the displacement and reduces it for guard hairs.

**Light inside and between fibres.** Yan and colleagues measured how
the inner structure of a fur fibre changes the distribution of outgoing
light in [Physically-Accurate Fur Reflectance](https://graphics.ucsd.edu/~henrik/papers/paper_fur.pdf).
Their [follow-up on global illumination](https://graphics.ucsd.edu/~henrik/papers/fur_bssrdf.pdf)
addresses light travelling among many fibres. The park shader uses a
tangent highlight, a warm rim and darker roots. It does not evaluate
either scattering model or measure how much hair blocks the sun.

## Next experiments in priority order

1. **Shape and grooming masks.** Sculpt the eyelids into the skin. Paint
   density, length and direction around the eyelids, lips, ear folds and
   collar. Check front and side views with a neutral coat first.
2. **Self-shadowing and coverage.** Test a low-resolution light-space
   opacity buffer around the dog. Compare the shadow under the ear and
   the backlit tail against the current shader. Evaluate silhouettes in
   motion for flicker. [Epic's performance guide](https://dev.epicgames.com/documentation/en-us/unreal-engine/groom-scalability-and-performance-with-unreal-engine)
   describes the quality and cost of a voxel approach. A full volume
   would need a separate GPU cost assessment.
3. **Distance and motion.** Try a deterministic subset of roots and fewer
   segments as the dog recedes. Match apparent coat thickness across
   transitions. Test delayed guide motion first on ears and tail, where
   longer hair makes it easiest to see.

## How to compare

Keep the camera, seed and output size fixed. Check the play bow at 1.3 s,
the leap at 6.67 s, the sniff at 12.9 s and the head tilt at 14.14 s.
Compare moving clips and stills. Use the same release build with and
without the puppy to measure incremental cost. Record presentation
intervals and GPU time separately. The frame rate of an encoded movie
is independent of live performance.
