"
I test `MPinDirectoryProject` on Tonel files in an in-memory file system: which strings `pin`
rewrites and whether the result is still valid Tonel.
"
Class {
	#name : #MPinDirectoryProjectTest,
	#superclass : #TestCase,
	#instVars : [
		'root',
		'file'
	],
	#category : #'MetacelloPin-Tests'
}

{ #category : #running }
MPinDirectoryProjectTest >> project [

	^ MPinDirectoryProject on: root
]

{ #category : #running }
MPinDirectoryProjectTest >> setUp [

	super setUp.
	root := FileSystem memory / 'src'.
	(root / 'BaselineOfSample') ensureCreateDirectory.
	file := root / 'BaselineOfSample' / 'BaselineOfSample.class.st'.
	file writeStreamDo: [ :stream | stream nextPutAll: MPinTestFixtures tonelSample ]
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testOccurrences [

	self assert: self project occurrences size equals: 4
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testPinRewritesOnlyLiterals [

	| before after |
	before := file contents.
	self project pinWith: MPinTestFixtures stubResolver.
	after := file contents.
	self assert: after lines size equals: before lines size.
	self assert: (after includesSubstring: MPinTestFixtures shaA , '/src'' "main"').
	self assert: (self project occurrences count: [ :each | each needsPin ]) equals: 0
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testPinnedFileIsStillValidTonel [

	self project pinWith: MPinTestFixtures stubResolver.
	self assert: (MPinScanner new scanTonelString: file contents) size equals: 4
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testSameUrlInClassCommentIsNotRewritten [

	| comment |
	comment := '"
I load ''github://newapplesho/aws-sdk-smalltalk/src'' by default.
"
'.
	file ensureDelete.
	file writeStreamDo: [ :stream |
		stream nextPutAll: comment , MPinTestFixtures tonelSample ].
	self project pinWith: MPinTestFixtures stubResolver.
	self assert: (file contents beginsWith: comment).
	self assert: (MPinScanner new scanTonelString: file contents) size equals: 4.
	self assert: (self project occurrences count: [ :each | each needsPin ]) equals: 0
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testNoTemporaryFileIsLeft [

	self project pinWith: MPinTestFixtures stubResolver.
	self assert: (root / 'BaselineOfSample') children size equals: 1
]

{ #category : #'tests-lock' }
MPinDirectoryProjectTest >> testLockFileWithParentInPath [
	"Outside a repository too, .. in the path must not send the search past the root."

	| folder project |
	folder := FileLocator temp asAbsolute / ('metacello-pin-test-' , UUID new asString36).
	[
		(folder / 'a' / 'src') ensureCreateDirectory.
		(folder / 'b') ensureCreateDirectory.
		project := MPinDirectoryProject on:
			           (folder fullName , '/b/../a/src') asFileReference.
		self
			assert: (MPinProjectLock on: project) file fullName
			equals: (folder / 'a' / 'src' / 'metacello.lock') fullName.
		(folder / 'a' / '.git') ensureCreateDirectory.
		self
			assert: (MPinProjectLock on: project) file fullName
			equals: (folder / 'a' / 'metacello.lock') fullName ] ensure: [ folder ensureDeleteAll ]
]

{ #category : #helpers }
MPinDirectoryProjectTest >> namesToLockIn: aName [

	^ ((self project baselinesToLock detect: [ :each | each name = aName ]) dependencies
		   collect: [ :each | each name ]) asArray
]

{ #category : #helpers }
MPinDirectoryProjectTest >> request: aName [
	"Answer the code that asks for the project aName."

	^ 'spec baseline: ''' , aName , ''' with: [ spec repository: ''github://o/' , aName
	  , ':main/src'' ].'
]

{ #category : #helpers }
MPinDirectoryProjectTest >> writeClass: aName superclass: aSuperclassName methods: aCollection [

	(root / aName) ensureCreateDirectory.
	(root / aName / (aName , '.class.st')) writeStreamDo: [ :stream |
			stream nextPutAll: 'Class {
	#name : #' , aName , ',
	#superclass : #' , aSuperclassName , ',
	#category : #' , aName , '
}
'.
			aCollection do: [ :each |
				stream nextPutAll: '
{ #category : #baselines }
' , aName , ' >> ' , each , '
]
' ] ]
]

{ #category : #helpers }
MPinDirectoryProjectTest >> writeParent [

	self writeClass: 'BaselineOfParent' superclass: 'BaselineOf' methods: {
			('baseline: spec [
	<baseline>
	self helper: spec.
	' , (self request: 'FromBaseline')).
			('helper: spec [
	' , (self request: 'FromHelper')).
			('other: spec [
	' , (self request: 'FromOther')) }
]

{ #category : #'tests-inheritance' }
MPinDirectoryProjectTest >> testLockFollowsSuperOnlyIfCalled [
	"Metacello does not run a method that a subclass overrides without calling super. The
	requests come in the order Metacello runs them."

	self writeParent.
	self writeClass: 'BaselineOfOver' superclass: 'BaselineOfParent' methods: {
			('baseline: spec [
	<baseline>
	' , (self request: 'Own')) }.
	self writeClass: 'BaselineOfSuper' superclass: 'BaselineOfParent' methods: {
			('baseline: spec [
	<baseline>
	super baseline: spec.
	' , (self request: 'Own')) }.
	self writeClass: 'BaselineOfHelper' superclass: 'BaselineOfParent' methods: {
			'baseline: spec [
	<baseline>
	self helper: spec' }.
	self assert: (self namesToLockIn: 'Over') equals: #( 'Own' ).
	self
		assert: (self namesToLockIn: 'Super')
		equals: #( 'FromHelper' 'FromBaseline' 'Own' ).
	self assert: (self namesToLockIn: 'Helper') equals: #( 'FromHelper' )
]

{ #category : #'tests-inheritance' }
MPinDirectoryProjectTest >> testLockUsesOverriddenHelper [
	"Without a <baseline> of its own, a class runs the inherited one, with its own helpers."

	self writeParent.
	self writeClass: 'BaselineOfChild' superclass: 'BaselineOfParent' methods: {
			('helper: spec [
	' , (self request: 'Own')) }.
	self assert: (self namesToLockIn: 'Child') equals: #( 'Own' 'FromBaseline' )
]

{ #category : #'tests-inheritance' }
MPinDirectoryProjectTest >> testSuperclassCycleEnds [

	#( #( 'BaselineOfA' 'BaselineOfB' ) #( 'BaselineOfB' 'BaselineOfA' ) ) do: [ :each |
		self writeClass: each first superclass: each second methods: {
				('baseline: spec [
	<baseline>
	super baseline: spec.
	' , (self request: each first last asString)) } ].
	self assert: (self namesToLockIn: 'A') asSet equals: #( 'A' 'B' ) asSet
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testDirectoryCanBeAFileTreeClass [

	| folder |
	folder := root / 'BaselineOfTree.package' / 'BaselineOfTree.class'.
	(folder / 'instance') ensureCreateDirectory.
	(folder / 'instance' / 'baseline..st') writeStreamDo: [ :stream |
		stream nextPutAll: 'baselines' , String lf , 'baseline: spec' , String lf
			, (self request: 'Other') ].
	self assert: (MPinDirectoryProject on: folder) occurrences size equals: 1
]

{ #category : #'tests-run' }
MPinDirectoryProjectTest >> testLockLeavesOutMethodsThatAreNotRun [
	"Metacello runs the <baseline> method and what it calls, nothing else."

	self writeClass: 'BaselineOfRun' superclass: 'BaselineOf' methods: {
			('baseline: spec [
	<baseline>
	' , (self request: 'Used')).
			('unused: spec [
	' , (self request: 'Unused')) }.
	self assert: (self namesToLockIn: 'Run') equals: #( 'Used' )
]

{ #category : #'tests-run' }
MPinDirectoryProjectTest >> testLockReadsHelpersWhereTheyAreCalled [
	"The requests of a helper count where it is called, inside the spec for: blocks there. So
	a request after the call wins, and a helper called for GemStone is not for Pharo."

	| baseline plan |
	self writeClass: 'BaselineOfRun' superclass: 'BaselineOf' methods: {
			'baseline: spec [
	<baseline>
	spec for: #common do: [
		self defaults: spec.
		spec baseline: ''X'' with: [ spec repository: ''github://o/X:v2/src'' ] ].
	spec for: #gemstone do: [ self gemstone: spec ]'.
			'defaults: spec [
	spec baseline: ''X'' with: [ spec repository: ''github://o/X:v1/src'' ]'.
			('gemstone: spec [
	' , (self request: 'GemStoneOnly')) }.
	baseline := self project baselinesToLock detect: [ :each | each name = 'Run' ].
	plan := MPinLockWalker
		        planFor: #( 'Run' )
		        of: { baseline }
		        platform: #( #common #pharo )
		        entries: [ :each | MPinLockEntry for: each sha: MPinTestFixtures shaA ].
	self
		assert: (plan entries collect: [ :each | each reference url ]) asArray
		equals: #( 'github://o/X:v2/src' ).
	self assert: plan skipped size equals: 1.
	self assert: (plan skipped first beginsWith: 'GemStoneOnly')
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testOnlyBaselineClassesAreBaselines [

	self writeClass: 'BaselineOfSampleTest' superclass: 'TestCase' methods: #(  ).
	self writeClass: 'BaselineOf' superclass: 'Object' methods: #(  ).
	self writeClass: 'BaselineOfChild' superclass: 'BaselineOfSample' methods: #(  ).
	self
		assert: (self project sources collect: [ :each | each name ]) asArray sorted
		equals: #( 'Child' 'Sample' )
]

{ #category : #'tests-inheritance' }
MPinDirectoryProjectTest >> testHelperOnlySuperclassIsNotRunOnItsOwn [
	"A superclass with helpers and no <baseline> method has no requests of its own; its
	helpers count where a subclass calls them."

	self writeClass: 'BaselineOfFooCommon' superclass: 'BaselineOf' methods: {
			('common: spec [
	' , (self request: 'Shared')) }.
	self writeClass: 'BaselineOfFoo' superclass: 'BaselineOfFooCommon' methods: {
			('baseline: spec [
	<baseline>
	self common: spec.
	' , (self request: 'Own')) }.
	self assert: (self namesToLockIn: 'FooCommon') equals: #(  ).
	self assert: (self namesToLockIn: 'Foo') equals: #( 'Shared' 'Own' )
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testSameBaselineInTwoPlacesFails [

	| copy |
	copy := root / 'old' / 'BaselineOfSample' / 'BaselineOfSample.class.st'.
	copy parent ensureCreateDirectory.
	copy writeStreamDo: [ :stream | stream nextPutAll: MPinTestFixtures tonelSample ].
	self
		should: [ self project baselinesToLock ]
		raise: MPinError
		withExceptionDo: [ :error |
			self assert: (error messageText includesSubstring: file fullName).
			self assert: (error messageText includesSubstring: copy fullName) ]
]

{ #category : #'tests-files' }
MPinDirectoryProjectTest >> testBaselineMayInheritFromAClassOutsideTheProject [
	"A shared superclass in another package, which is not in this image, may be a baseline."

	self writeClass: 'BaselineOfApp' superclass: 'AcmeSharedBaseline' methods: {
			('baseline: spec [
	<baseline>
	' , (self request: 'X')) }.
	self assert: (self namesToLockIn: 'App') equals: #( 'X' )
]
