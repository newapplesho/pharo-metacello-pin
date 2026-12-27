"
I test `metacello.lock`: writing and reading it, locking again from it, and loading from it.
`MPinStubResolver` and `MPinStubLoader` stand in for GitHub and Metacello.
"
Class {
	#name : #MPinLockfileTest,
	#superclass : #TestCase,
	#instVars : [
		'resolver'
	],
	#category : #'MetacelloPin-Tests'
}

{ #category : #running }
MPinLockfileTest >> lock [

	^ self lockFrom: nil
]

{ #category : #running }
MPinLockfileTest >> lock: aSource with: aLocker [

	^ aLocker lock:
		  (MPinScanner new scanMethodSource: aSource owner: #BaselineOfSample)
]

{ #category : #running }
MPinLockfileTest >> lockFrom: aLockfile [

	^ self lock: MPinTestFixtures baselineBody with: (self lockerFrom: aLockfile)
]

{ #category : #running }
MPinLockfileTest >> lockerFrom: aLockfile [

	^ (MPinLocker resolver: resolver)
		  previous: aLockfile;
		  yourself
]

{ #category : #running }
MPinLockfileTest >> plan [

	^ self lock planFor: 'Sample'
]

{ #category : #running }
MPinLockfileTest >> reread: aLockfile [

	^ MPinLockfile fromString: aLockfile ston
]

{ #category : #running }
MPinLockfileTest >> setUp [

	super setUp.
	resolver := MPinTestFixtures lockResolver
]

{ #category : #running }
MPinLockfileTest >> shaOf: aName in: aLockfile [

	^ (aLockfile entryNamed: aName) sha
]

{ #category : #running }
MPinLockfileTest >> update: aName to: aRef from: aLockfile [

	^ self lock: MPinTestFixtures baselineBody with: ((self lockerFrom: aLockfile)
			   update: aName to: aRef;
			   yourself)
]

{ #category : #running }
MPinLockfileTest >> updateAllFrom: aLockfile [

	^ self lock: MPinTestFixtures baselineBody with: ((self lockerFrom: aLockfile)
			   updateAll;
			   yourself)
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testChangedRootMovesOnlyWhatChanged [

	| first source second |
	first := self reread: self lock.
	resolver
		at: 'newapplesho/aws-sdk-smalltalk@HEAD' sha: MPinTestFixtures shaD;
		at: 'newapplesho/NeoYAML@v0.2.0' sha: MPinTestFixtures shaD.
	source := MPinTestFixtures baselineBody copyReplaceAll: 'v0.1.5' with: 'v0.2.0'.
	second := self lock: source with: (self lockerFrom: first).
	self assert: (self shaOf: 'NeoYAML' in: second) equals: MPinTestFixtures shaD.
	self assert: (self shaOf: 'AWS' in: second) equals: MPinTestFixtures shaA.
	self
		assert: (second changesFrom: first) asArray
		equals: #( 'updated NeoYAML v0.1.5 (bbbbbbb) -> v0.2.0 (ddddddd)' )
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testChangesListRemovedProjects [

	| first second |
	first := self lock.
	second := self
		          lock: 'baseline: spec
	spec baseline: ''NeoYAML'' with: [
		spec repository: ''github://newapplesho/NeoYAML:v0.1.5/src'' ]'
		          with: (self lockerFrom: first).
	self
		assert: (second changesFrom: first) asArray
		equals: #( 'removed AWS' 'removed DuckDB' 'removed GoogleCloud' )
]

{ #category : #'tests-loading' }
MPinLockfileTest >> testLoadLocksAllThenLoadsDependenciesFirst [

	| loader |
	loader := MPinStubLoader new.
	loader load: self plan baseline: 'Sample' repository: 'tonel:///src'.
	self
		assert: (loader log collect: [ :each |
				 ' ' join: ((each substrings: ' ') first: 2) ]) asArray
		equals: #( 'lock GoogleCloud' 'lock NeoYAML' 'lock AWS' 'lock DuckDB'
			   'load GoogleCloud' 'load NeoYAML' 'load AWS' 'load DuckDB' 'get Sample'
			   'load Sample' )
]

{ #category : #'tests-loading' }
MPinLockfileTest >> testLoadRefusesOtherLoadedVersion [

	| loader |
	loader := MPinStubLoader new.
	loader loaded at: 'AWS' put: MPinTestFixtures shaD.
	self
		should: [ loader load: self plan baseline: 'Sample' repository: 'tonel:///src' ]
		raise: MPinError.
	self assert: loader log isEmpty
]

{ #category : #'tests-loading' }
MPinLockfileTest >> testLoadDetectsKeptVersion [
	"Metacello kept other code although the lock names shaA."

	| loader |
	loader := MPinStubLoader new.
	loader keep: MPinTestFixtures shaD for: 'AWS'.
	self
		should: [ loader load: self plan baseline: 'Sample' repository: 'tonel:///src' ]
		raise: MPinError
]

{ #category : #'tests-loading' }
MPinLockfileTest >> testLoadFailsWhenDefinitionsOfProjectAreMissing [

	| loader |
	loader := MPinStubLoader new.
	loader leaveOutDefinitionsOf: 'Sample'.
	self
		should: [ loader load: self plan baseline: 'Sample' repository: 'tonel:///src' ]
		raise: MPinError.
	loader := MPinStubLoader new.
	loader leaveOutDefinitionsOf: 'AWS'.
	loader load: self plan baseline: 'Sample' repository: 'tonel:///src'.
	self assert: loader warnings size equals: 1
]

{ #category : #'tests-loading' }
MPinLockfileTest >> testLoadKeepsProjectFromDirectory [
	"AWS depends on the project itself: the copy on disk wins over the one on GitHub."

	| loader |
	resolver baselineNamed: 'AWS' source: (MPinTestFixtures
			 tonelClassNamed: 'BaselineOfAWS'
			 body: 'baseline: spec [
	spec baseline: ''Sample'' with: [ spec repository: ''github://newapplesho/sample:main/src'' ]').
	loader := MPinStubLoader new.
	loader load: self plan baseline: 'Sample' repository: 'tonel:///src'.
	self assert: loader log first equals: 'lock Sample tonel:///src'.
	self deny: (loader log anySatisfy: [ :each | each includesSubstring: 'newapplesho/sample' ])
]

{ #category : #'tests-loading' }
MPinLockfileTest >> testLoadRefusesCodeRegisteredFromElsewhere [
	"A local copy is not in a GitHub repository, so only Metacello knows about it."

	| loader |
	loader := MPinStubLoader new.
	loader registered at: 'AWS' put: 'tonel:///aws/src'.
	self
		should: [ loader load: self plan baseline: 'Sample' repository: 'tonel:///src' ]
		raise: MPinError.
	self assert: loader log isEmpty
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testMissingProjectIsLookedUpAgain [

	| first second |
	resolver := MPinStubResolver new.
	first := self reread: self lock.
	self assert: first missing size equals: 2.
	self deny: (first isUpToDateWith: first baselines).
	resolver := MPinTestFixtures lockResolver.
	second := self lockFrom: first.
	self assert: second missing isEmpty.
	self assert: (self shaOf: 'AWS' in: second) equals: MPinTestFixtures shaA
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testNoConnectionSignalsError [
	"A first lock must not write down half the tree."

	resolver disconnect.
	self should: [ self lock ] raise: MPinError.
	self
		should: [
			self
				lock: 'baseline: spec
	spec baseline: ''AWS'' with: [ spec repository: ''github://newapplesho/aws-sdk-smalltalk/src'' ]'
				with: (self lockerFrom: nil) ]
		raise: MPinError
]

{ #category : #running }
MPinLockfileTest >> lockOn: aPharoVersion from: aLockfile [
	"AWS needs NeoYAML on Pharo 13 only."

	resolver baselineNamed: 'AWS' source: (MPinTestFixtures
			 tonelClassNamed: 'BaselineOfAWS'
			 body: 'baseline: spec [
	spec for: #''pharo13.x'' do: [
		spec baseline: ''NeoYAML'' with: [
			spec repository: ''github://newapplesho/NeoYAML:main/src'' ] ].
	spec for: #( #''pharo13.x'' #''pharo14.x'' ) do: [
		spec baseline: ''GoogleCloud'' with: [
			spec repository: ''github://newapplesho/google-cloud-smalltalk:v0.0.8/src'' ] ]').
	^ self
		  lock: 'baseline: spec
	spec baseline: ''AWS'' with: [ spec repository: ''github://newapplesho/aws-sdk-smalltalk/src'' ]'
		  with: ((self lockerFrom: aLockfile)
				   platformAttributes: { #common. aPharoVersion };
				   yourself)
]

{ #category : #'tests-platform' }
MPinLockfileTest >> testBlockForSeveralVersionsIsLockedOnce [

	| first |
	first := self reread: (self lockOn: #'pharo14.x' from: nil).
	first platformAttributes: #( #common #'pharo13.x' ).
	self assert: first missing size equals: 1.
	self assert: first missing anyOne name equals: 'NeoYAML'.
	self assert: (first entryNamed: 'GoogleCloud') notNil
]

{ #category : #'tests-platform' }
MPinLockfileTest >> testOtherPlatformKeepsItsCommits [
	"Lock on 13, add nothing on 14, update on 14, and go back to 13."

	| on13 on14 updated |
	on13 := self reread: (self lockOn: #'pharo13.x' from: nil).
	on13 platformAttributes: #( #common #'pharo13.x' ).
	self assert: (self shaOf: 'NeoYAML' in: on13) equals: MPinTestFixtures shaA.
	resolver
		at: 'newapplesho/NeoYAML@main' sha: MPinTestFixtures shaD;
		at: 'newapplesho/aws-sdk-smalltalk@HEAD' sha: MPinTestFixtures shaD.
	on14 := self lockOn: #'pharo14.x' from: on13.
	self assert: on14 ston equals: on13 ston.
	self assert: (on14 entryNamed: 'NeoYAML') isNil.
	updated := self
		           lock: 'baseline: spec
	spec baseline: ''AWS'' with: [ spec repository: ''github://newapplesho/aws-sdk-smalltalk/src'' ]'
		           with: ((self lockerFrom: on13)
				            platformAttributes: #( #common #'pharo14.x' );
				            updateAll;
				            yourself).
	self assert: (self shaOf: 'AWS' in: updated) equals: MPinTestFixtures shaD.
	updated platformAttributes: #( #common #'pharo13.x' ).
	self assert: (self shaOf: 'NeoYAML' in: updated) equals: MPinTestFixtures shaA
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testEntryMustMatchTheBaseline [
	"A merge dropped the entry of NeoYAML, or it names another repository now."

	| lockfile others stolen |
	lockfile := self lock.
	others := lockfile projects reject: [ :each | each name = 'NeoYAML' ].
	stolen := MPinLockEntry
		          for: (MPinDependency
				           name: 'NeoYAML'
				           repository: 'github://example/NeoYAML:v0.1.5/src')
		          sha: MPinTestFixtures shaD.
	{ others. (others , { stolen }) } do: [ :each |
			| changed |
			changed := self reread: (MPinLockfile baselines: lockfile baselines projects: each).
			self deny: (changed isUpToDateWith: lockfile baselines).
			self assert: (changed entryNamed: 'NeoYAML') isNil ].
	self assert: (lockfile isUpToDateWith: lockfile baselines)
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testSameRootNeedsNoNetwork [

	| first |
	#( 'DuckDB' 'GoogleCloud' 'NeoYAML' ) do: [ :each |
		resolver baselineNamed: each source: MPinTestFixtures emptyBaseline ].
	first := self reread: self lock.
	resolver disconnect.
	self assert: (self lockFrom: first) identicalTo: first
]

{ #category : #'tests-file' }
MPinLockfileTest >> testStonIsReadBack [

	| lockfile copy |
	resolver at: 'newapplesho/aws-sdk-smalltalk@v2.1.0' sha: MPinTestFixtures shaB.
	lockfile := self update: 'AWS' to: 'v2.1.0' from: self lock.
	copy := self reread: lockfile.
	self assert: copy ston equals: lockfile ston.
	self assert: copy script equals: lockfile script.
	self assert: (copy entryNamed: 'AWS') overrideRef equals: 'v2.1.0'.
	self assert: (copy isUpToDateWith: lockfile baselines)
]

{ #category : #'tests-file' }
MPinLockfileTest >> testStonListsProjectsByName [

	self
		assert: (self lock projects collect: [ :each | each name ]) asArray
		equals: #( 'AWS' 'DuckDB' 'GoogleCloud' 'NeoYAML' )
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testUnchangedProjectIsNotReadAgain [

	| first second |
	first := self reread: self lock.
	resolver
		at: 'newapplesho/NeoYAML@v0.2.0' sha: MPinTestFixtures shaD;
		removeBaselineNamed: 'AWS'.
	second := self
		          lock: (MPinTestFixtures baselineBody copyReplaceAll: 'v0.1.5' with: 'v0.2.0')
		          with: (self lockerFrom: first).
	self assert: (self shaOf: 'NeoYAML' in: second) equals: MPinTestFixtures shaD.
	self assert: (second entryNamed: 'GoogleCloud') notNil
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testUpperCaseShaIsTheSameCommit [

	| source first |
	source := MPinTestFixtures baselineBody
		          copyReplaceAll: MPinTestFixtures shaC
		          with: MPinTestFixtures shaC asUppercase.
	first := self lock: source with: (self lockerFrom: nil).
	self assert: (self shaOf: 'DuckDB' in: first) equals: MPinTestFixtures shaC.
	self assert: (self reread: first) ston equals: first ston
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateKeepsDependenciesOfUnreadableBaseline [
	"At its new commit the baseline of AWS is missing, has a syntax error, or has one in only
	one of its methods."

	| first partly |
	first := self lock.
	resolver at: 'newapplesho/aws-sdk-smalltalk@HEAD' sha: MPinTestFixtures shaD.
	resolver baselineNamed: 'AWS' source: (MPinTestFixtures
			 tonelClassNamed: 'BaselineOfAWS'
			 body: 'baseline: spec [
	spec baseline: ''NeoYAML'' with: [ ) ]').
	self should: [ self updateAllFrom: first ] raise: MPinError.
	resolver removeBaselineNamed: 'AWS'.
	self should: [ self updateAllFrom: first ] raise: MPinError.
	partly := (MPinTestFixtures tonelClassNamed: 'BaselineOfAWS' body: 'baseline: spec [
	spec baseline: ''NeoYAML'' with: [
		spec repository: ''github://newapplesho/NeoYAML:main/src'' ]') , '
{ #category : #baselines }
BaselineOfAWS >> cloud: spec [
	spec baseline: := ''GoogleCloud''
]
'.
	resolver baselineNamed: 'AWS' source: partly.
	self should: [ self updateAllFrom: first ] raise: MPinError
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateFailsIfLockedProjectIsGone [
	"GoogleCloud had a commit, so it must not disappear from the lockfile."

	| first |
	first := self lock.
	resolver := MPinTestFixtures stubResolver
		            baselineNamed: 'AWS' source: MPinTestFixtures awsBaseline;
		            yourself.
	self should: [ self updateAllFrom: first ] raise: MPinError
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateGoesOnWithoutMissingProject [
	"GoogleCloud was never found, so there is nothing to protect."

	| first second |
	resolver := MPinTestFixtures stubResolver
		            baselineNamed: 'AWS' source: MPinTestFixtures awsBaseline;
		            yourself.
	first := self lock.
	self assert: (first entryNamed: 'GoogleCloud') isNil.
	resolver at: 'newapplesho/aws-sdk-smalltalk@HEAD' sha: MPinTestFixtures shaD.
	second := self updateAllFrom: first.
	self assert: (self shaOf: 'AWS' in: second) equals: MPinTestFixtures shaD.
	self assert: second missing size equals: 1
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateReturnsFromChosenRefToTag [

	| first second third |
	first := self lock.
	resolver
		at: 'newapplesho/NeoYAML@main' sha: MPinTestFixtures shaD;
		project: 'newapplesho/NeoYAML' tags: { ('v0.1.5' -> MPinTestFixtures shaB) }.
	second := self reread: (self update: 'NeoYAML' to: 'main' from: first).
	self assert: (self shaOf: 'NeoYAML' in: second) equals: MPinTestFixtures shaD.
	self assert: (second entryNamed: 'NeoYAML') overrideRef equals: 'main'.
	third := self updateAllFrom: second.
	self assert: (self shaOf: 'NeoYAML' in: third) equals: MPinTestFixtures shaB.
	self assert: (third entryNamed: 'NeoYAML') overrideRef isNil.
	self deny: (third warnings anySatisfy: [ :each | each includesSubstring: 'moved' ])
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateAllFollowsBranches [

	| first second |
	first := self lock.
	resolver at: 'newapplesho/aws-sdk-smalltalk@HEAD' sha: MPinTestFixtures shaD.
	second := self updateAllFrom: first.
	self assert: (self shaOf: 'AWS' in: second) equals: MPinTestFixtures shaD.
	self assert: (self shaOf: 'DuckDB' in: second) equals: MPinTestFixtures shaC
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateAllKeepsMovedTag [

	| first second |
	first := self lock.
	resolver
		at: 'newapplesho/NeoYAML@v0.1.5' sha: MPinTestFixtures shaD;
		project: 'newapplesho/NeoYAML' tags: { ('v0.1.5' -> MPinTestFixtures shaD) }.
	second := self updateAllFrom: first.
	self assert: (self shaOf: 'NeoYAML' in: second) equals: MPinTestFixtures shaB.
	self assert:
		(second warnings anySatisfy: [ :each | each beginsWith: 'the tag v0.1.5 of NeoYAML moved' ]).
	second := self update: 'NeoYAML' to: 'v0.1.5' from: second.
	self assert: (self shaOf: 'NeoYAML' in: second) equals: MPinTestFixtures shaD
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateOneProject [
	"v0.0.8 is a branch here, so it moves."

	| first second |
	first := self lock.
	resolver
		at: 'newapplesho/aws-sdk-smalltalk@HEAD' sha: MPinTestFixtures shaD;
		at: 'newapplesho/google-cloud-smalltalk@v0.0.8' sha: MPinTestFixtures shaD;
		branch: 'newapplesho/google-cloud-smalltalk@v0.0.8'.
	second := self update: 'GoogleCloud' to: nil from: first.
	self assert: (self shaOf: 'GoogleCloud' in: second) equals: MPinTestFixtures shaD.
	self assert: (self shaOf: 'AWS' in: second) equals: MPinTestFixtures shaA
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateRejectsUnknownAndPinnedProjects [

	| first |
	first := self lock.
	self should: [ self update: 'Nope' to: nil from: first ] raise: MPinError.
	self should: [ self update: 'DuckDB' to: nil from: first ] raise: MPinError.
	self should: [ self update: 'AWS' to: 'a/../b' from: first ] raise: MPinError
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateToRefStaysOnNextLock [

	| first second |
	first := self lock.
	resolver at: 'newapplesho/aws-sdk-smalltalk@v2.1.0' sha: MPinTestFixtures shaB.
	second := self reread: (self update: 'AWS' to: 'v2.1.0' from: first).
	self assert: (self shaOf: 'AWS' in: second) equals: MPinTestFixtures shaB.
	self assert: (self shaOf: 'AWS' in: (self lockFrom: second)) equals: MPinTestFixtures shaB
]

{ #category : #helpers }
MPinLockfileTest >> request: aName at: aRef [

	^ 'spec baseline: ''' , aName , ''' with: [ spec repository: ''github://o/' , aName , ':'
	  , aRef , '/src'' ]. '
]

{ #category : #helpers }
MPinLockfileTest >> sourceOfRequestsFor: aCollectionOfRefs [
	"Answer a baseline that asks for X once for each ref."

	^ 'baseline: spec
	' , ('' join: (aCollectionOfRefs collect: [ :each | self request: 'X' at: each ]))
]

{ #category : #helpers }
MPinLockfileTest >> setUpTwoVersionsOfX [

	resolver := MPinStubResolver new.
	resolver
		at: 'o/X@v1' sha: MPinTestFixtures shaA;
		at: 'o/X@v2' sha: MPinTestFixtures shaB;
		baselineNamed: 'X' source: MPinTestFixtures emptyBaseline
]

{ #category : #'tests-platform' }
MPinLockfileTest >> testConflictKeepsTheCommitOtherPlatformsNeed [
	"Y asks for X v1. On Pharo 12 the project asks for v2 itself, which wins there."

	| source on13 on12 |
	self setUpTwoVersionsOfX.
	resolver
		at: 'o/Y@main' sha: MPinTestFixtures shaC;
		baselineNamed: 'Y' source: (MPinTestFixtures
				 tonelClassNamed: 'BaselineOfY'
				 body: 'baseline: spec [
	' , (self request: 'X' at: 'v1')).
	source := 'baseline: spec
	' , (self request: 'Y' at: 'main') , 'spec for: #''pharo12.x'' do: [ '
	          , (self request: 'X' at: 'v2') , ' ]'.
	on13 := self lock: source with: ((self lockerFrom: nil)
			         platformAttributes: #( #common #'pharo13.x' );
			         yourself).
	on12 := self lock: source with: ((self lockerFrom: (self reread: on13))
			         platformAttributes: #( #common #'pharo12.x' );
			         updateAll;
			         yourself).
	self assert: (self shaOf: 'X' in: on12) equals: MPinTestFixtures shaB.
	on12 platformAttributes: #( #common #'pharo13.x' ).
	self assert: on12 missing isEmpty.
	self assert: (self shaOf: 'X' in: on12) equals: MPinTestFixtures shaA
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testLastOfEqualRequestsWins [

	| first second |
	self setUpTwoVersionsOfX.
	first := self lock: (self sourceOfRequestsFor: #( 'v1' 'v2' 'v1' )) with: (self lockerFrom: nil).
	self assert: (self shaOf: 'X' in: first) equals: MPinTestFixtures shaA.
	second := self lock: (self sourceOfRequestsFor: #( 'v1' 'v2' )) with: (self lockerFrom: nil).
	self assert: (self shaOf: 'X' in: second) equals: MPinTestFixtures shaB
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testSwappedRequestsAreAChange [

	| first second |
	self setUpTwoVersionsOfX.
	first := self reread:
		         (self lock: (self sourceOfRequestsFor: #( 'v1' 'v2' )) with: (self lockerFrom: nil)).
	second := self lock: (self sourceOfRequestsFor: #( 'v2' 'v1' )) with: (self lockerFrom: first).
	self deny: (first hasBaselines: second baselines).
	self assert: (self shaOf: 'X' in: second) equals: MPinTestFixtures shaA
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testOrderOfDifferentProjectsIsNoChange [

	| here there |
	here := MPinBaseline name: 'Sample' dependencies: {
			        (MPinDependency name: 'A' repository: 'github://o/A').
			        (MPinDependency name: 'B' repository: 'github://o/B') }.
	there := MPinBaseline name: 'Sample' dependencies: here dependencies reversed.
	self assert: (here isSameAs: there)
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testUnreadableBaselineIsReadAgain [
	"AWS could not be read at first, for example for want of a token."

	| first offline second |
	resolver removeBaselineNamed: 'AWS'.
	first := self reread: self lock.
	self assert: (first entryNamed: 'GoogleCloud') isNil.
	resolver disconnect.
	offline := self lockFrom: first.
	self assert: offline ston equals: first ston.
	resolver := MPinTestFixtures lockResolver.
	second := self lockFrom: first.
	self assert: (second entryNamed: 'AWS') warning isNil.
	self assert: (self shaOf: 'GoogleCloud' in: second) equals: MPinTestFixtures shaC.
	self assert: (self shaOf: 'GoogleCloud' in: (self updateAllFrom: first)) equals: MPinTestFixtures shaC
]

{ #category : #'tests-file' }
MPinLockfileTest >> testProjectNameWithUnderscoreIsReadBack [

	| lockfile |
	lockfile := (self lockerFrom: nil) lock: (MPinScanner new
			             scanMethodSource: MPinTestFixtures baselineBody
			             owner: #BaselineOfMy_App).
	self assert: (self reread: lockfile) baselines first name equals: 'My_App'.
	self
		should: [ MPinLockfile fromString: (lockfile ston copyReplaceAll: 'My_App' with: 'My/App') ]
		raise: MPinError
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testRemoteBaselineLeavesOutMethodsThatAreNotRun [

	| lockfile |
	resolver baselineNamed: 'AWS' source: (MPinTestFixtures
			 tonelClassNamed: 'BaselineOfAWS'
			 body: 'baseline: spec [
	<baseline>
	spec baseline: ''GoogleCloud'' with: [
		spec repository: ''github://newapplesho/google-cloud-smalltalk:v0.0.8/src'' ]
]

{ #category : #baselines }
BaselineOfAWS >> old: spec [
	spec baseline: ''DuckDB'' with: [
		spec repository: ''github://newapplesho/duckdb-smalltalk:main/src'' ]').
	lockfile := self lock.
	self
		assert: ((lockfile entryNamed: 'AWS') dependencies collect: [ :each | each name ]) asArray
		equals: #( 'GoogleCloud' )
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testScriptWarnsWhenADependencyRequiresTheProject [
	"The script cannot lock the project itself: only the one who evaluates it knows where it
	comes from. load can, so its plan has no such warning."

	| lockfile |
	resolver baselineNamed: 'AWS' source: (MPinTestFixtures
			 tonelClassNamed: 'BaselineOfAWS'
			 body: 'baseline: spec [
	<baseline>
	spec baseline: ''Sample'' with: [
		spec repository: ''github://newapplesho/sample:main/src'' ]').
	lockfile := self lock.
	self assert: lockfile plan requiresRoot.
	self assert: (lockfile script includesSubstring: '"WARNING: AWS requires Sample, this project.').
	self deny:
		(lockfile plan warnings anySatisfy: [ :each | each includesSubstring: 'this project' ])
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateAllKeepsTagMissingFromTagList [
	"A repository can have more tags than the list holds. A ref like a version that is not in
	the list stays where it is, unless the host knows a branch of that name."

	| first second |
	first := self lock.
	resolver
		at: 'newapplesho/NeoYAML@v0.1.5' sha: MPinTestFixtures shaD;
		project: 'newapplesho/NeoYAML' tags: #(  ).
	second := self updateAllFrom: first.
	self assert: (self shaOf: 'NeoYAML' in: second) equals: MPinTestFixtures shaB.
	self assert:
		(second warnings anySatisfy: [ :each | each beginsWith: 'the tag v0.1.5 of NeoYAML moved' ]).
	resolver branch: 'newapplesho/NeoYAML@v0.1.5'.
	second := self updateAllFrom: first.
	self assert: (self shaOf: 'NeoYAML' in: second) equals: MPinTestFixtures shaD
]

{ #category : #'tests-updating' }
MPinLockfileTest >> testUpdateMovesRequestThatAnotherBaselinePins [

	| occurrences first second |
	occurrences := (MPinScanner new
		                scanMethodSource: 'baseline: spec
	spec baseline: ''NeoYAML'' with: [ spec repository: ''github://newapplesho/NeoYAML:main/src'' ]'
		                owner: #BaselineOfA) , (MPinScanner new
		                scanMethodSource: 'baseline: spec
	spec baseline: ''NeoYAML'' with: [ spec repository: ''github://newapplesho/NeoYAML:'
			                , MPinTestFixtures shaA , '/src'' ]'
		                owner: #BaselineOfB).
	resolver at: 'newapplesho/NeoYAML@main' sha: MPinTestFixtures shaB.
	first := (self lockerFrom: nil) lock: occurrences.
	resolver at: 'newapplesho/NeoYAML@main' sha: MPinTestFixtures shaD.
	second := (self lockerFrom: first)
		          update: 'NeoYAML' to: nil;
		          lock: occurrences.
	self
		assert: ((second planFor: 'A') entryNamed: 'NeoYAML') sha
		equals: MPinTestFixtures shaD.
	self
		assert: ((second planFor: 'B') entryNamed: 'NeoYAML') sha
		equals: MPinTestFixtures shaA.
	self
		should: [
			(self lockerFrom: second)
				update: 'NeoYAML' to: nil;
				lock: occurrences allButFirst ]
		raise: MPinError
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testRemoteBaselineFromSuperclassIsWarned [
	"lock reads only the class of a dependency's baseline. What comes from its superclass is
	missing, so the entry gets a warning."

	| inherited |
	resolver baselineNamed: 'AWS' source: (MPinTestFixtures
			 tonelClassNamed: 'BaselineOfAWS'
			 body: 'helper: spec [').
	self assert: ((self lock entryNamed: 'AWS') warning includesSubstring: 'no <baseline> method').
	inherited := MPinTestFixtures tonelClassNamed: 'BaselineOfAWS' body: 'baseline: spec [
	<baseline>
	super baseline: spec'.
	resolver baselineNamed: 'AWS' source: (inherited
			 copyReplaceAll: '#superclass : #BaselineOf,'
			 with: '#superclass : #BaselineOfAWSCommon,').
	self assert:
		((self lock entryNamed: 'AWS') warning includesSubstring: 'superclass BaselineOfAWSCommon')
]

{ #category : #'tests-locking' }
MPinLockfileTest >> testMissingProjectIsAskedForOnce [
	"The locker walks the tree once for all baselines and once for each; a project that does
	not exist is asked for only the first time."

	| missing |
	missing := MPinDependency name: 'Gone' repository: 'github://o/gone:main/src'.
	(MPinLocker resolver: resolver) lockBaselines: {
			(MPinBaseline name: 'A' dependencies: { missing }).
			(MPinBaseline name: 'B' dependencies: { missing }) }.
	self assert: (resolver resolved occurrencesOf: 'o/gone') equals: 1
]
