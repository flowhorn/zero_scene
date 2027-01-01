# Fur in the park demo

The [puppy](PARK.md) is a test of short fur on a moving animal. Its body
uses overlapping procedural meshes. The seams at the hips and the shape
of the eyelids are still visible. Those are modelling issues. Adding more
strands will do little to change the silhouette in a side view.

## What the coat needs

**Stable roots and consistent flow.** [Epic's interpolation notes](https://dev.epicgames.com/documentation/en-us/unreal-engine/groom-interpolation-in-unreal-engine)
describe combining skin-triangle motion with guide orientation. The
[Houdini Hair Generate documentation](https://www.sidefx.com/docs/houdini/nodes/sop/hairgen.html)
discusses weighting by distance and skin primitive. Here, triangle weights
carry root translation. The interpolated normal and comb carry orientation.
We blend sparse guide controls once in the rest pose, separately on each
region, so turning the head cannot pull the chest hair towards the muzzle.
On a folded mesh, nearby points in 3D may be far apart along the skin.
Split such regions at partings or use surface distances before binding.

**Different scale and texture across the body.** In this
[dog portrait study](https://80.lv/articles/realistic-dog-portrait-experimenting-with-real-time-fur),
the artist compares close-up hair samples and uses different lengths
around the face and neck. Our golden puppy is stylized. The lengths are
artistic choices. Underfur is shorter, less glossy and more crimped on
the torso, ruff, haunches and tail. The muzzle has only short surface
hairs and separate whiskers. [SideFX's clumping controls](https://www.sidefx.com/docs/houdini/nodes/sop/hairclump.html)
illustrate why individual length differences should survive grouping.
Our approximation draws tips towards a shared triangle corner, limits
the displacement and reduces it for guard hairs. On coarse topology
this can reveal the mesh spacing.

**Light inside and between fibres.** Yan and colleagues measured how
the inner structure of a fur fibre changes the distribution of outgoing
light in [Physically-Accurate Fur Reflectance](https://graphics.ucsd.edu/~henrik/papers/paper_fur.pdf).
Their [follow-up on global illumination](https://graphics.ucsd.edu/~henrik/papers/fur_bssrdf.pdf)
addresses light travelling among many fibres. The park shader uses a
tangent highlight, a warm rim and darker roots. It does not evaluate
either scattering model or measure how much hair blocks the sun.

## Next experiments in priority order

1. **Shape and grooming masks.** Sculpt a continuous neck, shoulder and
   hip surface. Paint density, length and direction around the eyelids,
   lips, ear folds and collar. Check front and side views with a neutral
   coat first, then rebind guides to the new topology.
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
