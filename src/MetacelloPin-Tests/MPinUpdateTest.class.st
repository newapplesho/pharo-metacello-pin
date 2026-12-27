"
I test `outdated` and `update`: reading the ref comment that `pin` writes after the SHA,
such as `""v0.1.5""` (`MPinScanner`), the
versions `MPinUpdateFinder` offers, and `MPinUpdater` rewriting a method source, a baseline
in the image and a Tonel file.
"
Class {
	#name : #MPinUpdateTest,
	#superclass : #TestCase,
	#category : #'MetacelloPin-Tests'
}

{ #category : #running }
MPinUpdateTest >> checked [

	| occurrences finder |
	occurrences := self occurrences.
	finder := MPinUpdateFinder resolver: MPinTestFixtures updateResolver.
	occurrences do: [ :each | finder check: each ].
	^ occurrences
]

{ #category : #running }
MPinUpdateTest >> occurrences [

	^ MPinScanner new
		  scanMethodSource: MPinTestFixtures pinnedBaselineBody
		  owner: #BaselineOfSample
]

{ #category : #running }
MPinUpdateTest >> update: aSource with: anUpdater [

	^ anUpdater
		  pinSource: aSource
		  occurrences: (MPinScanner new scanMethodSource: aSource owner: #BaselineOfSample)
]

{ #category : #running }
MPinUpdateTest >> updater [

	^ MPinUpdater resolver: MPinTestFixtures updateResolver
]

{ #category : #'tests-outdated' }
MPinUpdateTest >> testBranchThatMovedIsOutdated [

	| aws |
	aws := self checked second.
	self assert: aws statusString equals: 'outdated'.
	self assert: aws updates size equals: 1.
	self assert: aws updates first kind equals: #branch.
	self assert: aws updates first sha equals: MPinTestFixtures shaC.
	self assert: aws note equals: 'main -> main moved to ccccccc'
]

{ #category : #'tests-outdated' }
MPinUpdateTest >> testBranchThatDidNotMoveIsUpToDate [

	| aws |
	aws := self occurrences second.
	(MPinUpdateFinder resolver: (MPinStubResolver new
			  at: 'newapplesho/aws-sdk-smalltalk@main' sha: MPinTestFixtures shaB;
			  yourself)) check: aws.
	self assert: aws statusString equals: 'up to date'.
	self deny: aws isOutdated
]

{ #category : #'tests-outdated' }
MPinUpdateTest >> testMovedTagIsReportedButNotChosen [

	| resolver occurrences neoYAML updated |
	resolver := MPinStubResolver new
		            project: 'newapplesho/NeoYAML'
		            tags: { ('v0.1.5' -> MPinTestFixtures shaD) };
		            yourself.
	occurrences := self occurrences.
	neoYAML := occurrences first.
	(MPinUpdateFinder resolver: resolver) check: neoYAML.
	self assert: neoYAML updates first kind equals: #movedTag.
	self assert: (neoYAML note includesSubstring: 'WARNING').
	updated := (MPinUpdater resolver: resolver)
		           projectName: 'NeoYAML';
		           pinSource: MPinTestFixtures pinnedBaselineBody occurrences: occurrences.
	self assert: updated equals: MPinTestFixtures pinnedBaselineBody
]

{ #category : #'tests-outdated' }
MPinUpdateTest >> testNewerTagsNewestFirst [

	| neoYAML |
	neoYAML := self checked first.
	self assert: neoYAML statusString equals: 'outdated'.
	self
		assert: (neoYAML updates collect: [ :each | each label ]) asArray
		equals: #( 'v0.10.0' 'v0.2.0' ).
	self
		assert: neoYAML note
		equals: 'v0.1.5 -> v0.10.0 (ccccccc), v0.2.0 (bbbbbbb)'
]

{ #category : #'tests-outdated' }
MPinUpdateTest >> testPinWithoutRefCommentHasNothingToCompare [

	| duckDB |
	duckDB := self checked third.
	self assert: duckDB refComment isNil.
	self assert: duckDB statusString equals: 'no ref'.
	self deny: duckDB isOutdated
]

{ #category : #'tests-scanning' }
MPinUpdateTest >> testScannerReadsRefComment [

	| occurrences source |
	occurrences := self occurrences.
	source := MPinTestFixtures pinnedBaselineBody.
	self assert: occurrences first originalRef equals: 'v0.1.5'.
	self assert: occurrences second originalRef equals: 'main'.
	self assert: (source at: occurrences first replacementStop) equals: $".
	self assert: occurrences third replacementStop equals: occurrences third sourceStop
]

{ #category : #'tests-scanning' }
MPinUpdateTest >> testCommentThatIsNotARefIsIgnored [

	| occurrences |
	occurrences := MPinScanner new
		               scanMethodSource: 'baseline: spec
	spec baseline: ''Foo'' with: [
		spec repository: ''github://o/foo:' , MPinTestFixtures shaA , '/src'' "pinned for the 1.x line" ]'
		               owner: #BaselineOfSample.
	self assert: occurrences first refComment equals: 'pinned for the 1.x line'.
	self assert: occurrences first originalRef isNil
]

{ #category : #'tests-update' }
MPinUpdateTest >> testUpdateIsValidAndStable [

	| once twice |
	once := self update: MPinTestFixtures pinnedBaselineBody with: self updater.
	self assert: (RBParser parseMethod: once) notNil.
	twice := self update: once with: self updater.
	self assert: twice equals: once
]

{ #category : #'tests-update' }
MPinUpdateTest >> testUpdateMovesEveryPinToNewest [

	| updated |
	updated := self update: MPinTestFixtures pinnedBaselineBody with: self updater.
	self assert: (updated includesSubstring:
			 '''github://newapplesho/NeoYAML:' , MPinTestFixtures shaC , '/src'' "v0.10.0" ]').
	self assert: (updated includesSubstring:
			 '''github://newapplesho/aws-sdk-smalltalk:' , MPinTestFixtures shaC
			 , '/src'' "main" ]').
	self deny: (updated includesSubstring: 'v0.1.5').
	self assert: (updated includesSubstring:
			 '''github://newapplesho/duckdb-smalltalk:' , MPinTestFixtures shaC , '/src'' ]')
]

{ #category : #'tests-update' }
MPinUpdateTest >> testUpdateOneProject [

	| updated |
	updated := self
		           update: MPinTestFixtures pinnedBaselineBody
		           with: (self updater
				            projectName: 'AWS';
				            yourself).
	self assert: (updated includesSubstring: MPinTestFixtures shaA , '/src'' "v0.1.5"').
	self assert: (updated includesSubstring:
			 'aws-sdk-smalltalk:' , MPinTestFixtures shaC , '/src'' "main"')
]

{ #category : #'tests-update' }
MPinUpdateTest >> testUpdateOneProjectToRef [

	| updated |
	updated := self
		           update: MPinTestFixtures pinnedBaselineBody
		           with: (self updater
				            projectName: 'NeoYAML';
				            ref: 'v0.2.0';
				            yourself).
	self assert: (updated includesSubstring:
			 'NeoYAML:' , MPinTestFixtures shaB , '/src'' "v0.2.0"').
	self assert: (updated includesSubstring:
			 'aws-sdk-smalltalk:' , MPinTestFixtures shaB , '/src'' "main"')
]

{ #category : #'tests-update' }
MPinUpdateTest >> testUpdateRecompilesInImage [

	| baselineClass project occurrences |
	baselineClass := BaselineOf newAnonymousSubclass.
	baselineClass compile: MPinTestFixtures pinnedBaselineBody classified: 'baselines'.
	project := MPinImageProject on: baselineClass.
	occurrences := project updateWith: (MPinUpdater new
			                update: (MPinUpdate label: 'v0.2.0' sha: MPinTestFixtures shaB kind: #tag)
			                of: project occurrences first;
			                yourself).
	self assert: ((baselineClass >> #baseline:) sourceCode includesSubstring:
			 'NeoYAML:' , MPinTestFixtures shaB , '/src'' "v0.2.0"').
	self assert: (baselineClass >> #baseline:) protocolName equals: 'baselines'.
	self assert: occurrences first statusString equals: 'updated'.
	self assert: occurrences first note equals: 'v0.1.5 -> v0.2.0 (bbbbbbb)'
]

{ #category : #'tests-update' }
MPinUpdateTest >> testUpdateLeavesSameNameFromOtherRepository [
	"A SHA of one repository does not exist in the other."

	| source baselineClass project updated |
	source := 'baseline: spec
	<baseline>
	spec for: #''pharo12.x'' do: [
		spec baseline: ''Foo'' with: [
			spec repository: ''github://o/foo:' , MPinTestFixtures shaA , '/src'' "v1.0.0" ] ].
	spec for: #''pharo13.x'' do: [
		spec baseline: ''Foo'' with: [
			spec repository: ''github://p/foo:' , MPinTestFixtures shaA , '/src'' "v1.0.0" ] ]'.
	baselineClass := BaselineOf newAnonymousSubclass.
	baselineClass compile: source.
	project := MPinImageProject on: baselineClass.
	project updateWith: (MPinUpdater new
			 update: (MPinUpdate label: 'v2.0.0' sha: MPinTestFixtures shaB kind: #tag)
			 of: project occurrences first;
			 yourself).
	updated := (baselineClass >> #baseline:) sourceCode.
	self assert: (updated includesSubstring: 'o/foo:' , MPinTestFixtures shaB).
	self assert: (updated includesSubstring: 'p/foo:' , MPinTestFixtures shaA , '/src'' "v1.0.0"')
]

{ #category : #'tests-update' }
MPinUpdateTest >> testBugsAreNotReportedAsReferenceErrors [
	"Only an MPinError is about the reference. A resolver that is nil is a bug."

	| occurrences |
	occurrences := self occurrences.
	self
		should: [ (MPinUpdateFinder resolver: nil) check: occurrences first ]
		raise: MessageNotUnderstood.
	self
		should: [
				(MPinPinner resolver: nil)
					pinSource: MPinTestFixtures baselineBody
					occurrences: (MPinScanner new
							 scanMethodSource: MPinTestFixtures baselineBody
							 owner: #BaselineOfSample) ]
		raise: MessageNotUnderstood
]

{ #category : #'tests-update' }
MPinUpdateTest >> testUpdateRewritesTonelFile [

	| root file |
	root := FileSystem memory / 'src'.
	(root / 'BaselineOfSample') ensureCreateDirectory.
	file := root / 'BaselineOfSample' / 'BaselineOfSample.class.st'.
	file writeStreamDo: [ :stream |
			stream nextPutAll: (MPinTestFixtures
					 tonelClassNamed: 'BaselineOfSample'
					 body: (MPinTestFixtures pinnedBaselineBody withUnixLineEndings
							  copyReplaceAll: 'baseline: spec'
							  with: 'baseline: spec [')) ].
	(MPinDirectoryProject on: root) updateWith: self updater.
	self assert: (file contents includesSubstring:
			 'NeoYAML:' , MPinTestFixtures shaC , '/src'' "v0.10.0"').
	self assert: (MPinScanner new scanTonelString: file contents) size equals: 3
]
