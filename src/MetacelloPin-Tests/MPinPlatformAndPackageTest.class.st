"
I test the baseline forms other than a plain Tonel `spec baseline:with:`:
- `spec for: ... do:` blocks: each reference records the platforms of its blocks, and
  `lock` skips it on other platforms;
- `spec package: ... with:` from another repository: pinned, never locked;
- FileTree baselines, read remotely by `lock` and rewritten on disk by `pin`.
"
Class {
	#name : #MPinPlatformAndPackageTest,
	#superclass : #TestCase,
	#category : #'MetacelloPin-Tests'
}

{ #category : #fixtures }
MPinPlatformAndPackageTest >> fileTreeMethod [
	"A FileTree method file: protocol line, source, LF line endings."

	^ 'baselines
baseline: spec
	<baseline>
	spec for: #common do: [
		spec baseline: ''NeoYAML'' with: [
			spec repository: ''github://newapplesho/NeoYAML:v0.1.5/src'' ] ]'
		  withUnixLineEndings
]

{ #category : #running }
MPinPlatformAndPackageTest >> lock: aSource with: aResolver [

	^ (MPinLocker resolver: aResolver)
		  platformAttributes: #( #common #squeakCommon #pharo #'pharo13.x' );
		  lock: (self occurrencesIn: aSource)
]

{ #category : #running }
MPinPlatformAndPackageTest >> occurrencesIn: aSource [

	^ MPinScanner new scanMethodSource: aSource owner: #BaselineOfSample
]

{ #category : #fixtures }
MPinPlatformAndPackageTest >> platformBaseline [

	^ 'baseline: spec
	<baseline>
	spec for: #common do: [
		spec baseline: ''AWS'' with: [
			spec repository: ''github://newapplesho/aws-sdk-smalltalk/src'' ].
		spec for: #''pharo13.x'' do: [
			spec baseline: ''NeoYAML'' with: [
				spec repository: ''github://newapplesho/NeoYAML:v0.1.5/src'' ] ] ].
	spec for: #gemstone do: [
		spec baseline: ''DuckDB'' with: [
			spec repository: ''github://newapplesho/duckdb-smalltalk:main/src'' ] ].
	spec for: #( #''pharo3.x'' #''pharo4.x'' ) do: [
		spec baseline: ''GoogleCloud'' with: [
			spec repository: ''github://newapplesho/google-cloud-smalltalk:main/src'' ] ]'
]

{ #category : #'tests-filetree' }
MPinPlatformAndPackageTest >> testDirectoryPinsFileTreeBaseline [

	| root file occurrences contents |
	root := FileSystem memory / 'repository'.
	file := root / 'BaselineOfSample.package' / 'BaselineOfSample.class' / 'instance'
	        / 'baseline..st'.
	file parent ensureCreateDirectory.
	file writeStreamDo: [ :stream | stream nextPutAll: self fileTreeMethod ].
	occurrences := (MPinDirectoryProject on: root) occurrences.
	self assert: occurrences size equals: 1.
	self assert: occurrences first location equals: 'BaselineOfSample>>baseline:'.
	(MPinDirectoryProject on: root) pinWith: MPinTestFixtures stubResolver.
	contents := file contents.
	self assert: (contents beginsWith: 'baselines' , String lf , 'baseline: spec').
	self assert: (contents includesSubstring:
			 'NeoYAML:' , MPinTestFixtures shaB , '/src'' "v0.1.5" ]').
	self assert: (RBParser parseMethod: (MPinScanner fileTreeSourceIn: contents)) notNil
]

{ #category : #'tests-filetree' }
MPinPlatformAndPackageTest >> testFileTreePath [

	self
		assert: ((MPinReference fromString: 'github://o/p:main/repository')
				 fileTreeClassPathFor: 'Foo')
		equals: 'repository/BaselineOfFoo.package/BaselineOfFoo.class'.
	#( 'baseline..st' 'baselinecommon..st' 'version_1.st' ) do: [ :each |
		self assert: (MPinResolver isFileTreeMethodFileName: each) ].
	#( '../x.st' 'a/b.st' 'baseline..json' 'a%2Fb.st' 'x.st?y' ) do: [ :each |
		self deny: (MPinResolver isFileTreeMethodFileName: each) ]
]

{ #category : #'tests-filetree' }
MPinPlatformAndPackageTest >> testLockFollowsFileTreeBaseline [

	| resolver lockfile |
	resolver := MPinTestFixtures stubResolver
		            fileTreeBaselineNamed: 'AWS' source: self fileTreeMethod;
		            yourself.
	lockfile := self
		            lock: 'baseline: spec
	spec baseline: ''AWS'' with: [
		spec repository: ''github://newapplesho/aws-sdk-smalltalk/src'' ]'
		            with: resolver.
	self
		assert: (lockfile entries collect: [ :each | each name ]) asArray
		equals: #( 'NeoYAML' 'AWS' ).
	self assert: (lockfile entryNamed: 'NeoYAML') requiredBy equals: 'AWS'.
	self deny: (lockfile warnings anySatisfy: [ :each | each includesSubstring: 'BaselineOfAWS' ])
]

{ #category : #'tests-package' }
MPinPlatformAndPackageTest >> testLockWarnsAboutUnpinnedPackageOnly [

	| lockfile |
	lockfile := self
		            lock: 'baseline: spec
	spec package: ''Foo-Core'' with: [ spec repository: ''github://o/foo:main/src'' ].
	spec package: ''Bar-Core'' with: [
		spec repository: ''github://o/bar:' , MPinTestFixtures shaA , '/src'' ]'
		            with: MPinStubResolver new.
	self assert: lockfile entries isEmpty.
	self assert: lockfile warnings size equals: 1.
	self assert: (lockfile warnings first includesSubstring: 'package Foo-Core').
	self assert: (lockfile warnings first includesSubstring: 'pin it in its baseline')
]

{ #category : #'tests-platform' }
MPinPlatformAndPackageTest >> testLockSkipsOtherPlatforms [

	| resolver lockfile script |
	resolver := MPinTestFixtures stubResolver.
	lockfile := self lock: self platformBaseline with: resolver.
	self
		assert: (lockfile entries collect: [ :each | each name ]) asSet
		equals: #( 'AWS' 'NeoYAML' ) asSet.
	self assert: lockfile skipped size equals: 2.
	self assert: (lockfile skipped first includesSubstring: 'DuckDB (for #gemstone)').
	script := lockfile script.
	self assert:
		(script includesSubstring: '"Skipped, for another platform: BaselineOfSample>>baseline: DuckDB').
	self shouldnt: [ RBParser parseExpression: script ] raise: Error
]

{ #category : #'tests-package' }
MPinPlatformAndPackageTest >> testPinsPackageFromAnotherRepository [

	| source occurrences pinned |
	source := 'baseline: spec
	spec package: ''NeoYAML-Core'' with: [
		spec repository: ''github://newapplesho/NeoYAML:v0.1.5/src'' ]'.
	occurrences := self occurrencesIn: source.
	self assert: occurrences first statusString equals: 'unpinned'.
	pinned := (MPinPinner resolver: MPinTestFixtures stubResolver)
		          pinSource: source
		          occurrences: occurrences.
	self assert: (pinned includesSubstring:
			 'NeoYAML:' , MPinTestFixtures shaB , '/src'' "v0.1.5" ]')
]

{ #category : #'tests-package' }
MPinPlatformAndPackageTest >> testPackageNameMustBeSafe [

	| occurrences |
	occurrences := self occurrencesIn: 'baseline: spec
	spec package: ''Foo Core'' with: [ spec repository: ''github://o/foo:main/src'' ]'.
	self assert: occurrences first statusString equals: 'unsupported'
]

{ #category : #'tests-platform' }
MPinPlatformAndPackageTest >> testScannerRecordsPlatforms [

	| occurrences pharo13 |
	occurrences := self occurrencesIn: self platformBaseline.
	self
		assert: (occurrences collect: [ :each | each platforms ]) asArray
		equals: {
				{ #( #common ) }.
				{ #( #'pharo13.x' ). #( #common ) }.
				{ #( #gemstone ) }.
				{ #( #'pharo3.x' #'pharo4.x' ) } }.
	pharo13 := #( #common #pharo #'pharo13.x' ).
	self
		assert: (occurrences collect: [ :each | each appliesTo: pharo13 ]) asArray
		equals: #( true true false false ).
	self deny: (occurrences second appliesTo: #( #common #pharo #'pharo12.x' )).
	self assert: occurrences first platformLabel isNil.
	self assert: occurrences third platformLabel equals: '#gemstone'.
	self assert: (occurrences third printString endsWith: '(for #gemstone)')
]

{ #category : #'tests-platform' }
MPinPlatformAndPackageTest >> testUnknownPlatformAppliesEverywhere [

	| occurrence |
	occurrence := (self occurrencesIn: 'baseline: spec
	spec for: self platformName do: [
		spec baseline: ''Foo'' with: [ spec repository: ''github://o/foo:main/src'' ] ]')
		              first.
	self assert: occurrence platforms equals: #( nil ).
	self assert: (occurrence appliesTo: #( #common ))
]
