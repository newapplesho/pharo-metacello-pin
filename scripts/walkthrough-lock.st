"Walkthrough: how lock follows a dependency tree.

Paste this file into a Playground, select everything and choose Print it (Ctrl+P) to see
the lock script. To follow the code, choose Debug it (Ctrl+Shift+D) instead, press Over
until the line that sends lock:, then press Into. Useful places to stop:
- MPinLockWalker>>walk takes requests (MPinDependency, one per repository: string) from a
  queue, one at a time.
- MPinLockWalker>>follow:requiredBy: adds the requests of one baseline to the queue and
  skips those for another platform.
- MPinLocker>>entryFor: chooses the commit of a project, and readBaselineOf: reads its
  baseline there (Tonel first, then FileTree).
- MPinLockWalker>>checkConflict:requiredBy: warns when a project that is already locked is
  asked for again with a different repository: string.
- MPinLockWalker>>inLoadOrder: puts dependencies before the baselines that need them.

It uses the test fixtures, so it needs the Tests group (make load loads it). It does not
use the network: MPinStubResolver answers made-up SHAs (1111..., 2222...) and baseline
sources for made-up projects under github://example/.

The tree:
  Root -+- Mid v1.0 (1111...)
        |    +- Leaf v1.0 (3333...)     not the Leaf version that Root asks for
        |    +- NoTonel main (4444...)  has no baseline source, in Tonel or FileTree
        |    +- GsOnly main (5555...)   only inside spec for: #gemstone do: [ ... ]
        +- Leaf v2.0 (2222...)        a FileTree baseline

What to look for in the result:
- NoTonel is in the script although Root does not name it: lock follows the dependencies
  of Mid.
- Leaf stays at 2222..., the version Root asks for (closest to Root), with a conflict
  warning. Its baseline is read from FileTree.
- NoTonel is locked, but lock cannot read its baseline, so it warns and stops there.
- GsOnly is not locked: it is only for GemStone, and this image is Pharo. The script lists
  it as skipped.
- The load order is Leaf, NoTonel, Mid: dependencies first."

| sha root mid leaf resolver occurrences lockfile |
sha := [ :digit | String new: 40 withAll: digit ].

"The root baseline, as the source of its baseline: method."
root := 'baseline: spec
	<baseline>
	spec for: #common do: [
		spec baseline: ''Mid'' with: [ spec repository: ''github://example/Mid:v1.0/src'' ].
		spec baseline: ''Leaf'' with: [ spec repository: ''github://example/Leaf:v2.0/src'' ] ]'.

"Mid is a Tonel file: tonelClassNamed:body: (below) wraps the method in a Tonel class
 definition, so the method starts with 'baseline: spec [' as in a Tonel file. Leaf is a
 FileTree method file: the protocol on the first line, then the method source."
mid := 'baseline: spec [
	<baseline>
	spec for: #common do: [
		spec baseline: ''Leaf'' with: [ spec repository: ''github://example/Leaf:v1.0/src'' ].
		spec baseline: ''NoTonel'' with: [
			spec repository: ''github://example/NoTonel:main/src'' ] ].
	spec for: #gemstone do: [
		spec baseline: ''GsOnly'' with: [
			spec repository: ''github://example/GsOnly:main/src'' ] ]'.
leaf := 'baselines
baseline: spec
	<baseline>'.

resolver := MPinStubResolver new
	at: 'example/Mid@v1.0' sha: (sha value: $1);
	at: 'example/Leaf@v2.0' sha: (sha value: $2);
	at: 'example/Leaf@v1.0' sha: (sha value: $3);
	at: 'example/NoTonel@main' sha: (sha value: $4);
	at: 'example/GsOnly@main' sha: (sha value: $5);
	baselineNamed: 'Mid' source: (MPinTestFixtures tonelClassNamed: 'BaselineOfMid' body: mid);
	fileTreeBaselineNamed: 'Leaf' source: leaf;
	yourself.

occurrences := MPinScanner new scanMethodSource: root owner: #BaselineOfRoot.
lockfile := (MPinLocker resolver: resolver) lock: occurrences.
lockfile script
