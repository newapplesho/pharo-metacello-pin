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
	self
		assert: (lockfile plan requirerOf: (lockfile entryNamed: 'NeoYAML'))
		equals: 'AWS'.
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
	self assert: (lockfile warnings first includesSubstring: 'not locked: Foo-Core').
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
	self assert: (lockfile skipped first includesSubstring: 'DuckDB, required by root (for #gemstone)').
	script := lockfile script.
	self assert:
		(script includesSubstring: '"Skipped, for another platform: DuckDB, required by root').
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
		assert: (occurrences collect: [ :each | each platforms blocks ]) asArray
		equals: {
				{ #( #common ) }.
				{ #( #'pharo13.x' ). #( #common ) }.
				{ #( #gemstone ) }.
				{ #( #'pharo3.x' #'pharo4.x' ) } }.
	pharo13 := #( #common #pharo #'pharo13.x' ).
	self
		assert: (occurrences collect: [ :each | each platforms appliesTo: pharo13 ]) asArray
		equals: #( true true false false ).
	self deny: (occurrences second platforms appliesTo: #( #common #pharo #'pharo12.x' )).
	self assert: occurrences first platforms label isEmpty.
	self assert: occurrences third platforms label equals: '#gemstone'.
	self assert: (occurrences third printString endsWith: '(for #gemstone)')
]

{ #category : #'tests-platform' }
MPinPlatformAndPackageTest >> testUnknownPlatformAppliesEverywhere [

	| occurrence |
	occurrence := (self occurrencesIn: 'baseline: spec
	spec for: self platformName do: [
		spec baseline: ''Foo'' with: [ spec repository: ''github://o/foo:main/src'' ] ]')
		              first.
	self assert: occurrence platforms blocks equals: #( nil ).
	self assert: (occurrence platforms appliesTo: #( #common ))
]

{ #category : #running }
MPinPlatformAndPackageTest >> refsLockedIn: aSource [
	"Answer the ref chosen for NeoYAML on Pharo 13."

	| resolver |
	resolver := MPinTestFixtures stubResolver
		            at: 'newapplesho/NeoYAML@v0.2.0' sha: MPinTestFixtures shaD;
		            yourself.
	^ (self lock: aSource with: resolver) entries collect: [ :each | each reference ref ]
]

{ #category : #'tests-platform' }
MPinPlatformAndPackageTest >> testMostSpecificPlatformWins [
	"Metacello chooses the same on Pharo 12 to 15: v0.2.0 in each of these."

	| old new |
	old := 'spec baseline: ''NeoYAML'' with: [
		spec repository: ''github://newapplesho/NeoYAML:v0.1.5/src'' ]'.
	new := old copyReplaceAll: 'v0.1.5' with: 'v0.2.0'.
	{
		('spec for: #common do: [ {1} ]. spec for: #''pharo13.x'' do: [ {2} ]').
		('spec for: #''pharo13.x'' do: [ {2} ]. spec for: #common do: [ {1} ]').
		('spec for: #common do: [ {1} ]. spec for: #common do: [ {2} ]').
		('spec for: #common do: [ {2} ]. {1}').
		('spec for: #( #common #''pharo13.x'' ) do: [ {2} ]. spec for: #pharo do: [ {1} ]').
		('spec for: #''pharo13.x'' do: [ spec for: #common do: [ {1} ] ]. spec for: #pharo do: [ {2} ]') }
		do: [ :each |
			self
				assert:
				(self refsLockedIn: 'baseline: spec
	' , (each format: { old. new })) asArray
				equals: #( 'v0.2.0' ) ]
]

{ #category : #'tests-package' }
MPinPlatformAndPackageTest >> testPackageNamedLikeTheProjectIsNotTheProject [

	| lockfile |
	lockfile := self lock: 'baseline: spec
	<baseline>
	spec for: #common do: [
		spec package: ''Sample'' with: [
			spec repository: ''github://newapplesho/twilio:main/src'' ] ]' with: MPinTestFixtures stubResolver.
	{ lockfile. (MPinLockfile fromString: lockfile ston) } do: [ :each |
			| plan |
			plan := each planFor: 'Sample'.
			self deny: plan requiresRoot.
			self assert: plan warnings size equals: 1.
			self assert: (plan warnings first beginsWith: 'not locked: Sample, required by root') ]
]

{ #category : #'tests-package' }
MPinPlatformAndPackageTest >> testCommitOfPinnedPackageCountsForItsRepository [
	"load checks that every package of a repository came from a locked commit. A package that
	a baseline asks for by SHA is one."

	| lockfile |
	lockfile := self lock: 'baseline: spec
	<baseline>
	spec baseline: ''AWS'' with: [
		spec repository: ''github://newapplesho/aws-sdk-smalltalk/src'' ].
	spec package: ''AWS-Extras'' with: [
		spec repository: ''github://newapplesho/aws-sdk-smalltalk:' , MPinTestFixtures shaD
		, '/src'' ]' with: MPinTestFixtures stubResolver.
	{ lockfile. (MPinLockfile fromString: lockfile ston) } do: [ :each |
			| plan |
			plan := each planFor: 'Sample'.
			self deny: (plan warnings anySatisfy: [ :warning | warning includesSubstring: 'AWS-Extras' ]).
			self
				assert: (MPinLoader new lockedCommitsOf: (plan entryNamed: 'AWS') in: plan) asSet
				equals: { MPinTestFixtures shaA. MPinTestFixtures shaD } asSet ]
]

{ #category : #'tests-package' }
MPinPlatformAndPackageTest >> testEmptyNameIsNotLocked [

	| lockfile |
	lockfile := self lock: 'baseline: spec
	<baseline>
	spec baseline: '''' with: [
		spec repository: ''github://newapplesho/NeoYAML:v0.1.5/src'' ]' with: MPinTestFixtures stubResolver.
	lockfile := MPinLockfile fromString: lockfile ston.
	self assert: lockfile projects isEmpty.
	self assert: ((lockfile planFor: 'Sample') warnings anySatisfy: [ :each |
			 each includesSubstring: 'baseline name must be alphanumeric' ])
]
