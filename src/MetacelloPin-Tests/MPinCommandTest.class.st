"
I test how `MPinCommand` reads its arguments and what `run` answers for help, an unknown
command and a missing directory, and I run `lock`, `load` and `update` on a small project in
a temporary directory. `MPinStubResolver` and `MPinStubLoader` stand in for GitHub and
Metacello.
"
Class {
	#name : #MPinCommandTest,
	#superclass : #TestCase,
	#instVars : [
		'directory',
		'output',
		'loader',
		'resolver'
	],
	#category : #'MetacelloPin-Tests'
}

{ #category : #helpers }
MPinCommandTest >> commandOn: anArray [

	^ MPinCommand arguments: anArray stdout: (WriteStream on: String new)
]

{ #category : #helpers }
MPinCommandTest >> lockApp: anArray [

	^ (MPinCommand
		   arguments: { 'lock'. (directory / 'app' / 'src') fullName } , anArray
		   stdout: (WriteStream on: String new))
		  resolver: resolver;
		  run
]

{ #category : #helpers }
MPinCommandTest >> writeOtherBaseline: aMethodSource [

	self writeBaselineNamed: 'Other' body: aMethodSource superclass: 'BaselineOf'
]

{ #category : #helpers }
MPinCommandTest >> lockFile [

	^ directory / 'metacello.lock'
]

{ #category : #helpers }
MPinCommandTest >> runCommand: aCommand [

	^ self runCommand: aCommand options: #(  )
]

{ #category : #helpers }
MPinCommandTest >> runArguments: anArray [

	output := WriteStream on: String new.
	^ (MPinCommand arguments: anArray stdout: output)
		  resolver: resolver;
		  loader: loader;
		  run
]

{ #category : #helpers }
MPinCommandTest >> runCommand: aCommand options: anArray [
	"Run aCommand on src in my temporary project and answer its failure message or nil."

	^ self runArguments: { aCommand. (directory / 'src') fullName } , anArray
]

{ #category : #running }
MPinCommandTest >> setUp [

	super setUp.
	directory := FileLocator temp asAbsolute / ('metacello-pin-test-' , UUID new asString36).
	(directory / '.git') ensureCreateDirectory.
	self writeBaseline: MPinTestFixtures tonelSample.
	loader := MPinStubLoader new.
	resolver := MPinTestFixtures lockResolver
]

{ #category : #running }
MPinCommandTest >> tearDown [

	directory ensureDeleteAll.
	super tearDown
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLoadAsksWhichBaseline [

	self writeOtherBaseline: 'baseline: spec ['.
	self
		assert: (self runCommand: 'load')
		equals: 'choose one with --baseline Name; found: Other, Sample'.
	self assert: (self runCommand: 'load' options: #( '--baseline' 'Nope' )) equals: 'no BaselineOfNope found'.
	self assert: loader log isEmpty.
	self assert: (self runCommand: 'load' options: #( '--baseline' 'Sample' )) isNil
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLoadLocksThenLoadsTheProject [

	| command |
	self assert: (self runCommand: 'load') isNil.
	self assert: self lockFile exists.
	self assert: (loader log last beginsWith: 'load Sample tonel://').
	self assert: (loader log first beginsWith: 'lock ').
	command := MPinCommand
		           arguments: { 'load'. (directory / 'src') fullName }
		           stdout: (WriteStream on: String new).
	command
		resolver: resolver;
		loader: loader.
	self deny: command shouldSaveImage.
	command run.
	self assert: command shouldSaveImage
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockedFailsWithoutLockFile [

	#( 'lock' 'load' ) do: [ :each |
			self assert: ((self runCommand: each options: #( '--locked' )) beginsWith: 'no ').
			self deny: self lockFile exists ].
	self assert: loader log isEmpty
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockedFailsWhenOutOfDate [

	| before |
	self runCommand: 'lock'.
	before := self lockFile contents.
	resolver disconnect.
	self
		assert: (self runCommand: 'lock' options: #( '--locked' )) isNil
		description: 'up to date, and checked without asking the resolver'.
	self writeBaseline:
		(MPinTestFixtures tonelSample copyReplaceAll: 'v0.1.5' with: 'v0.2.0').
	#( 'lock' 'load' ) do: [ :each |
		self assert: ((self runCommand: each options: #( '--locked' )) includesSubstring: 'is out of date') ].
	self assert: self lockFile contents equals: before.
	self assert: loader log isEmpty
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockWritesFileInRepositoryRoot [

	self assert: (self runCommand: 'lock') isNil.
	self assert: self lockFile exists.
	self deny: (directory / 'src' / 'metacello.lock') exists.
	self assert: (output contents includesSubstring: 'added NeoYAML v0.1.5 (bbbbbbb)').
	self runCommand: 'lock'.
	self assert: (output contents includesSubstring: ', 0 change(s)')
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLoadTakesDependenciesOfChosenBaselineOnly [

	self writeOtherBaseline: 'baseline: spec [
	spec baseline: ''DuckDB'' with: [
		spec repository: ''github://newapplesho/duckdb-smalltalk:' , MPinTestFixtures shaC
		, '/src'' ]'.
	self assert: (self runCommand: 'load' options: #( '--baseline' 'Other' )) isNil.
	self
		assert: (loader log collect: [ :each | (each substrings: ' ') second ]) asSet
		equals: #( 'DuckDB' 'Other' ) asSet
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockedDoesNotWrite [

	| edited |
	self runCommand: 'lock'.
	edited := self lockFile contents , String lf.
	self lockFile ensureDelete.
	self lockFile writeStreamDo: [ :stream | stream nextPutAll: edited ].
	self assert: (self runCommand: 'lock' options: #( '--locked' )) isNil.
	self assert: self lockFile contents equals: edited
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockKeepsFileWhenBaselinesCannotBeRead [

	| before |
	self runCommand: 'lock'.
	before := self lockFile contents.
	self writeBaseline: (MPinTestFixtures tonelSampleWith: 'baseline: spec
	spec baseline: := ''AWS''').
	self assert: ((self runCommand: 'lock') includesSubstring: 'cannot parse BaselineOfSample>>').
	self writeBaseline: (MPinTestFixtures tonelSampleWith: 'baseline: spec
	spec baseline: ''AWS'' with: [ )').
	self assert: ((self runCommand: 'lock') beginsWith: 'cannot read ' , self baselineFile fullName).
	self baselineFile ensureDelete.
	self assert: ((self runCommand: 'lock') beginsWith: 'no BaselineOf* in ').
	self assert: self lockFile contents equals: before
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockWithoutConnectionWritesNothing [

	resolver disconnect.
	self assert: (self runCommand: 'lock') equals: 'no connection'.
	self deny: self lockFile exists
]

{ #category : #tests }
MPinCommandTest >> testOptionWithoutValueFails [

	self runCommand: 'lock'.
	#( '--package' '--package=' ) do: [ :each |
		self
			assert: (self runCommand: 'update' options: { each })
			equals: '--package needs a value' ].
	self
		assert: (self runCommand: 'load' options: #( '--baseline' '--locked' ))
		equals: '--baseline needs a value'
]

{ #category : #'tests-lock' }
MPinCommandTest >> testProjectsInOneRepositoryKeepTheirOwnLock [

	| own |
	self runCommand: 'lock'.
	own := directory / 'app' / 'metacello.lock'.
	(directory / 'app' / 'src' / 'BaselineOfApp') ensureCreateDirectory.
	(directory / 'app' / 'src' / 'BaselineOfApp' / 'BaselineOfApp.class.st') writeStreamDo: [
		:stream |
		stream nextPutAll:
			(MPinTestFixtures tonelClassNamed: 'BaselineOfApp' body: 'baseline: spec [') ].
	self assert: ((self lockApp: #(  )) includesSubstring: 'is for the directory src, not app/src').
	self assert: (self lockApp: { '--lockfile'. own fullName }) isNil.
	self assert: own exists.
	self assert: (self lockApp: #(  )) isNil.
	self assert: (self lockFile contents includesSubstring: 'NeoYAML').
	self assert: (self runCommand: 'lock') isNil
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockWritesScriptOnRequest [

	| script |
	script := directory / 'lock.st'.
	self runCommand: 'lock' options: { '--output'. script fullName }.
	self assert: (script contents includesSubstring: 'baseline: ''GoogleCloud'';').
	self assert: self lockFile exists
]

{ #category : #'tests-lock' }
MPinCommandTest >> testFailedUpdateLeavesLockFile [

	| before |
	self runCommand: 'lock'.
	before := self lockFile contents.
	resolver disconnect.
	self assert: (self runCommand: 'update') notNil.
	self assert: self lockFile contents equals: before
]

{ #category : #'tests-lock' }
MPinCommandTest >> testUpdateMovesLockFileOnly [

	| baseline |
	self runCommand: 'lock'.
	baseline := self baselineFile contents.
	resolver at: 'newapplesho/aws-sdk-smalltalk@HEAD' sha: MPinTestFixtures shaD.
	self assert: (self runCommand: 'update') isNil.
	self assert:
		(output contents includesSubstring: 'updated AWS HEAD (aaaaaaa) -> HEAD (ddddddd)').
	self assert: (output contents includesSubstring: '1 reference(s) have a SHA').
	self assert: self baselineFile contents equals: baseline
]

{ #category : #'tests-lock' }
MPinCommandTest >> testUpdateWithoutLockFileRewritesBaseline [

	self writeBaseline: MPinTestFixtures pinnedTonelSample.
	resolver := MPinTestFixtures updateResolver.
	self runCommand: 'update' options: #( '--package' 'NeoYAML@v0.2.0' ).
	self assert: (self baselineFile contents includesSubstring: '"v0.2.0"').
	self deny: self lockFile exists
]

{ #category : #tests }
MPinCommandTest >> testHelpSucceeds [

	self assert: (self commandOn: #( 'help' )) run isNil.
	self assert: (self commandOn: #(  )) run isNil
]

{ #category : #tests }
MPinCommandTest >> testMissingDirectoryFailsWithMessage [

	| missing |
	missing := FileLocator imageDirectory / 'metacello-pin-no-such-directory'.
	self deny: missing exists.
	self
		assert: (self commandOn: { 'check'. missing fullName }) run
		equals: 'not a directory: ' , missing resolve fullName
]

{ #category : #tests }
MPinCommandTest >> testOutputPath [

	self assert: (self commandOn: #( 'lock' )) outputPath isNil.
	self assert: (self commandOn: #( 'lock' '--output=a.st' )) outputPath equals: 'a.st'.
	self
		assert: (self commandOn: #( 'lock' '--output' 'b.st' )) outputPath
		equals: 'b.st'
]

{ #category : #tests }
MPinCommandTest >> testPositionalArgumentsSkipOutput [

	self
		assert:
		(self commandOn: #( 'lock' '--output' 'b.st' 'src' )) positionalArguments asArray
		equals: #( 'lock' 'src' ).
	self
		assert:
		(self commandOn: #( 'lock' 'src' '--output=a.st' )) positionalArguments asArray
		equals: #( 'lock' 'src' )
]

{ #category : #tests }
MPinCommandTest >> testUnknownCommandFails [

	self
		assert: (self commandOn: #( 'frobnicate' )) run
		equals: 'unknown command: frobnicate'
]

{ #category : #tests }
MPinCommandTest >> testPositionalArgumentsSkipPackage [

	self
		assert:
		(self commandOn: #( 'update' '--package' 'NeoYAML@v0.2.0' 'src' ))
			positionalArguments asArray
		equals: #( 'update' 'src' ).
	self
		assert: ((self commandOn: #( 'update' '--package=NeoYAML' )) optionAt: '--package')
		equals: 'NeoYAML'.
	self assert: ((self commandOn: #( 'update' )) optionAt: '--package') isNil.
	self assert: (self commandOn: #( 'update' '--package' 'NeoYAML@v0.2.0' )) packageName equals: 'NeoYAML'.
	self assert: (self commandOn: #( 'update' '--package' 'NeoYAML@v0.2.0' )) packageRef equals: 'v0.2.0'.
	self assert: (self commandOn: #( 'update' '--package' 'NeoYAML' )) packageRef isNil
]

{ #category : #helpers }
MPinCommandTest >> baselineFile [

	^ directory / 'src' / 'BaselineOfSample' / 'BaselineOfSample.class.st'
]

{ #category : #helpers }
MPinCommandTest >> writeBaseline: aString [

	self baselineFile parent ensureCreateDirectory.
	self baselineFile ensureDelete.
	self baselineFile writeStreamDo: [ :stream | stream nextPutAll: aString ]
]

{ #category : #helpers }
MPinCommandTest >> namesLoaded [

	^ (loader log collect: [ :each | (each substrings: ' ') second ]) asSet
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLoadFollowsOtherBaselinesOfTheProject [
	"Other gets Inherited from its superclass, and what Sample needs through a local
	repository."

	self writeBaseline: (MPinTestFixtures tonelSample).
	self writeBaselineNamed: 'Common' body: 'baseline: spec [
	spec baseline: ''Inherited'' with: [
		spec repository: ''github://newapplesho/duckdb-smalltalk:' , MPinTestFixtures shaC
		, '/src'' ]' superclass: 'BaselineOf'.
	self writeBaselineNamed: 'Other' body: 'baseline: spec [
	super baseline: spec.
	spec baseline: ''Sample'' with: [ spec repository: ''tonel:///src'' ]' superclass: 'BaselineOfCommon'.
	self assert: (self runCommand: 'load' options: #( '--baseline' 'Other' )) isNil.
	self
		assert: self namesLoaded
		equals: #( 'AWS' 'DuckDB' 'GoogleCloud' 'Inherited' 'NeoYAML' 'Other' ) asSet.
	loader := MPinStubLoader new.
	self assert: (self runCommand: 'load' options: #( '--baseline' 'Common' )) isNil.
	self assert: self namesLoaded equals: #( 'Common' 'Inherited' ) asSet
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockedFailsWithoutCommitForProject [

	resolver := MPinTestFixtures stubResolver
		            baselineNamed: 'AWS' source: MPinTestFixtures awsBaseline;
		            yourself.
	self assert: (self runCommand: 'lock') isNil.
	#( 'lock' 'load' ) do: [ :each |
		self assert: ((self runCommand: each options: #( '--locked' )) includesSubstring:
				 'has no commit for GoogleCloud') ].
	self assert: loader log isEmpty
]

{ #category : #'tests-lock' }
MPinCommandTest >> testOutputCannotBeTheLockFile [

	self assert: ((self runCommand: 'lock' options: {
				  '--output'.
				  (directory / 'src' / '..' / 'metacello.lock') fullName }) beginsWith: '--output ').
	self deny: self lockFile exists
]

{ #category : #'tests-lock' }
MPinCommandTest >> testSkipsClonesOfIceberg [

	| clone |
	clone := directory / 'src' / 'pharo-local' / 'iceberg' / 'BaselineOfNeoJSON'.
	clone ensureCreateDirectory.
	(clone / 'BaselineOfNeoJSON.class.st') writeStreamDo: [ :stream |
		stream nextPutAll:
			(MPinTestFixtures tonelClassNamed: 'BaselineOfNeoJSON' body: 'baseline: spec [') ].
	self assert: (self runCommand: 'load') isNil
]

{ #category : #'tests-lock' }
MPinCommandTest >> testUpdateMovesPinsNextToAnotherProjectsLock [

	| pinned |
	self runCommand: 'lock'.
	pinned := directory / 'lib' / 'BaselineOfLib'.
	pinned ensureCreateDirectory.
	(pinned / 'BaselineOfLib.class.st') writeStreamDo: [ :stream |
		stream nextPutAll: MPinTestFixtures pinnedTonelSample ].
	resolver := MPinTestFixtures updateResolver.
	self
		assert: (self runArguments: { 'update'. (directory / 'lib') fullName. '--package'. 'NeoYAML@v0.2.0' })
		equals: nil.
	self assert:
		((pinned / 'BaselineOfLib.class.st') contents includesSubstring: '"v0.2.0"')
]

{ #category : #'tests-lock' }
MPinCommandTest >> testUpdateWithMissingLockFileFails [

	| before |
	self writeBaseline: MPinTestFixtures pinnedTonelSample.
	before := self baselineFile contents.
	resolver := MPinTestFixtures updateResolver.
	self assert: ((self
			  runCommand: 'update'
			  options: { '--lockfile'. (directory / 'typo.lock') fullName }) beginsWith: 'no lock file ').
	self assert: self baselineFile contents equals: before
]

{ #category : #helpers }
MPinCommandTest >> writeBaselineNamed: aName body: aMethodSource superclass: aClassName [

	| folder |
	folder := directory / 'src' / ('BaselineOf' , aName).
	folder ensureCreateDirectory.
	(folder / (folder basename , '.class.st')) writeStreamDo: [ :stream |
		stream nextPutAll:
			((MPinTestFixtures tonelClassNamed: folder basename body: aMethodSource)
				 copyReplaceAll: '#BaselineOf,'
				 with: '#' , aClassName , ',') ]
]

{ #category : #tests }
MPinCommandTest >> testUnknownOptionFails [
	"A misspelled --locked must not write the lock file."

	{
		(#( 'lock' '--lokced' ) -> 'lock has no option --lokced').
		(#( 'lock' '--package' 'AWS' ) -> 'lock has no option --package').
		(#( 'pin' '--locked' ) -> 'pin has no option --locked').
		(#( 'lock' '--locked=true' ) -> '--locked takes no value') } do: [ :each |
		self
			assert: (self runCommand: each key first options: each key allButFirst)
			equals: each value ].
	self
		assert: (self runCommand: 'lock' options: #( '-locked' ))
		equals: 'unexpected argument: -locked'.
	self deny: self lockFile exists
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLoadFailsWithoutCommitForProject [
	"Metacello would load any version of GoogleCloud."

	| command |
	resolver := MPinTestFixtures stubResolver
		            baselineNamed: 'AWS' source: MPinTestFixtures awsBaseline;
		            yourself.
	command := self commandOn: { 'load'. (directory / 'src') fullName }.
	command
		resolver: resolver;
		loader: loader.
	self assert: (command run includesSubstring: 'nothing loaded: not found, or private: GoogleCloud').
	self deny: command shouldSaveImage.
	self assert: loader log isEmpty
]

{ #category : #'tests-lock' }
MPinCommandTest >> testLockedLoadNeedsOnlyTheChosenBaseline [

	self writeOtherBaseline: 'baseline: spec [
	spec baseline: ''Gone'' with: [ spec repository: ''github://o/gone:main/src'' ]'.
	self assert: (self runCommand: 'lock') isNil.
	self assert: (self runCommand: 'load' options: #( '--locked' '--baseline' 'Sample' )) isNil.
	self assert:
		((self runCommand: 'load' options: #( '--locked' '--baseline' 'Other' )) includesSubstring:
			 'has no commit for Gone')
]

{ #category : #tests }
MPinCommandTest >> testMissingFolderFailsBeforeTheNetwork [

	resolver disconnect.
	#( '--lockfile' '--output' ) do: [ :each |
		self assert: ((self
				  runCommand: 'lock'
				  options: { each. (directory / 'none' / 'a.lock') fullName }) beginsWith:
				 'the folder for ' , each , ' does not exist') ].
	self deny: self lockFile exists
]

{ #category : #tests }
MPinCommandTest >> testSameBaselineInTwoPlacesStopsLockAndLoad [
	"With a Tonel copy and an old copy of one baseline, lock could follow one and load load
	the other."

	| copy |
	self assert: (self runCommand: 'lock') isNil.
	copy := directory / 'src' / 'old' / 'BaselineOfSample' / 'BaselineOfSample.class.st'.
	copy parent ensureCreateDirectory.
	copy writeStreamDo: [ :stream | stream nextPutAll: MPinTestFixtures tonelSample ].
	#( #( 'lock' ) #( 'load' ) #( 'load' '--locked' ) ) do: [ :each |
		self assert: ((self runCommand: each first options: each allButFirst) includesSubstring:
				 'BaselineOfSample is in more than one place') ]
]

{ #category : #'tests-lock' }
MPinCommandTest >> testUpdateAfterMovingTheProjectFails [
	"The lock file names src, which is gone: it belongs to the moved project, so update must
	not move the pins in the baselines instead."

	| moved before |
	self assert: (self runCommand: 'lock') isNil.
	self writeBaseline: MPinTestFixtures pinnedTonelSample.
	moved := directory / 'source'.
	(directory / 'src') renameTo: 'source'.
	before := (moved / 'BaselineOfSample' / 'BaselineOfSample.class.st') contents.
	resolver := MPinTestFixtures updateResolver.
	self assert: ((self runArguments: { 'update'. moved fullName }) includesSubstring:
			 'is for the directory src, not source').
	self
		assert: (moved / 'BaselineOfSample' / 'BaselineOfSample.class.st') contents
		equals: before
]
