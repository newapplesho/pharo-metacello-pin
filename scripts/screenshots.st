"Take the GUI screenshots in docs/images/, used in the GUI section of the README.
 Run from the repository root with: make screenshots
 The script creates BaselineOfDemo from scripts/screenshots/BaselineOfDemo.class.st, a
 baseline that pins three public projects at old versions. It then opens the GUI on it,
 presses Outdated (this calls the GitHub API), chooses the second version of NeoYAML and
 presses Update, and saves a screenshot before Outdated, after it and after Update. It
 quits without saving the image, so BaselineOfDemo does not stay in it.
 The versions in the screenshots are what GitHub answers on the day you run it."

| root source baseline presenter window snap |
root := (FileLocator imageDirectory / '..') resolve.
source := (root / 'scripts' / 'screenshots' / 'BaselineOfDemo.class.st') contents.
baseline := (BaselineOf << #BaselineOfDemo)
	package: 'BaselineOfDemo';
	install.
((MPinSafeTonelParser parseString: source) select: [ :each | each isMethodDefinition ])
	do: [ :each |
		baseline
			compile: (each source copyReplaceAll: String lf with: String cr)
			classified: 'baselines' ].

snap := [ :name |
	"Let Morphic draw the window completely before taking the picture."
	10 timesRepeat: [
		World doOneCycleNow.
		(Delay forMilliseconds: 50) wait ].
	PNGReadWriter
		putForm: window window imageForm
		onFileNamed: (root / 'docs' / 'images' / name) fullName.
	Stdio stdout nextPutAll: 'wrote docs/images/' , name; lf; flush ].

presenter := MPinPresenter new.
window := presenter open.
window window extent: 1100 @ 520.
(presenter instVarNamed: 'baselineList')
	applyFilter: 'Demo';
	selectItem: baseline.
snap value: 'gui-baseline.png'.
presenter outdated.
(presenter instVarNamed: 'occurrenceTable') selectItem:
	((presenter instVarNamed: 'occurrenceTable') items detect: [ :each |
		each projectName = 'NeoYAML' ]).
(presenter instVarNamed: 'versionList') selectIndex: 2.
snap value: 'gui-outdated.png'.
presenter update.
snap value: 'gui-updated.png'.
window close
