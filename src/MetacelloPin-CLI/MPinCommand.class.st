"
I run one `metacello-pin` command: `check`, `pin`, `lock`, `load`, `outdated`, `update` or
`help`. Each is a method of mine with that name; `commands` lists them with the options they
take.

`MPinCommandLineHandler` (Pharo 12 and 13) and `MPinClapCommand` (Pharo 14 and later) give me the
arguments and an output stream. They exit with status 0 when `run` answers nil and 1 when
it answers a failure message. After a successful `load` they also save the image
(`shouldSaveImage`).
"
Class {
	#name : #MPinCommand,
	#superclass : #Object,
	#instVars : [
		'arguments',
		'stdout',
		'resolver',
		'loader',
		'projectLock',
		'shouldSaveImage'
	],
	#category : #'MetacelloPin-CLI'
}

{ #category : #'instance creation' }
MPinCommand class >> arguments: anArray stdout: aStream [

	^ self new setArguments: anArray stdout: aStream
]

{ #category : #commands }
MPinCommand >> check [

	| occurrences unpinned |
	occurrences := self project occurrences.
	self report: (MPinReport on: occurrences).
	unpinned := occurrences count: [ :each | each needsPin ].
	unpinned > 0 ifTrue: [
		self fail: unpinned printString , ' unpinned baseline reference(s)' ].
	self printLine: occurrences size printString , ' reference(s), none unpinned'
]

{ #category : #checking }
MPinCommand >> checkArguments [
	"Signal MPinError for an option the command does not take, so that a misspelled --locked
	does not go unnoticed in CI."

	| options |
	options := self commands
		           at: self commandName
		           ifAbsent: [
				           self printUsage.
				           ^ self fail: 'unknown command: ' , self commandName ].
	(arguments select: [ :each | each beginsWith: '--' ]) do: [ :each |
		(options includes: (each copyUpTo: $=)) ifFalse: [
			self fail: self commandName , ' has no option ' , each ] ].
	options do: [ :each | self checkValueOf: each ].
	self positionalArguments size > 2 ifTrue: [
		self fail: 'unexpected argument: ' , (self positionalArguments at: 3) ]
]

{ #category : #checking }
MPinCommand >> checkOutput [
	"--output must not overwrite metacello.lock. Check its folder before the network is used."

	self outputPath ifNil: [ ^ self ].
	self checkFolderOf: self outputPath asFileReference for: '--output'.
	self outputPath asFileReference asAbsolute canonicalize = self projectLock file ifFalse: [
		^ self ].
	self fail: '--output is for the lock script and cannot be ' , self projectLock file fullName
		, '; to choose the place of the lock file, use --lockfile'
]

{ #category : #checking }
MPinCommand >> checkFolderOf: aFileReference for: anOption [

	aFileReference asAbsolute parent isDirectory ifFalse: [
		self fail: 'the folder for ' , anOption , ' does not exist: '
			, aFileReference asAbsolute parent fullName ]
]

{ #category : #checking }
MPinCommand >> checkValueOf: anOption [

	| value |
	(self optionsWithValue includes: anOption) ifFalse: [
		^ (arguments anySatisfy: [ :each | each beginsWith: anOption , '=' ]) ifTrue: [
			  self fail: anOption , ' takes no value' ] ].
	(arguments anySatisfy: [ :each | (each copyUpTo: $=) = anOption ]) ifFalse: [ ^ self ].
	value := self optionAt: anOption.
	(value isEmptyOrNil or: [ value beginsWith: '--' ]) ifTrue: [
		self fail: anOption , ' needs a value' ]
]

{ #category : #accessing }
MPinCommand >> commandName [

	^ (self positionalArguments isEmpty or: [ arguments includes: '--help' ])
		  ifTrue: [ 'help' ]
		  ifFalse: [ self positionalArguments first ]
]

{ #category : #accessing }
MPinCommand >> commands [
	"Answer the options of each command."

	^ Dictionary new
		  at: 'check' put: #(  );
		  at: 'help' put: #( '--help' );
		  at: 'load' put: #( '--locked' '--baseline' '--lockfile' );
		  at: 'lock' put: #( '--locked' '--output' '--lockfile' );
		  at: 'outdated' put: #(  );
		  at: 'pin' put: #(  );
		  at: 'update' put: #( '--package' '--lockfile' );
		  yourself
]

{ #category : #private }
MPinCommand >> fail: aString [

	^ MPinError signal: aString
]

{ #category : #commands }
MPinCommand >> help [

	self printUsage
]

{ #category : #testing }
MPinCommand >> isLocked [

	^ arguments includes: '--locked'
]

{ #category : #commands }
MPinCommand >> load [

	| source plan |
	source := self sourceToLoad.
	plan := (self lockfileFor: source name) planFor: source name.
	self loader load: plan baseline: source name repository: source repository.
	self printWarnings: self loader warnings.
	shouldSaveImage := true.
	self printLine: source name , ' loaded with ' , plan entries size printString
		, ' locked baseline(s)'
]

{ #category : #accessing }
MPinCommand >> loader [

	^ loader ifNil: [ loader := MPinLoader new ]
]

{ #category : #accessing }
MPinCommand >> loader: aLoader [

	loader := aLoader
]

{ #category : #commands }
MPinCommand >> lock [

	| lockfile |
	self checkOutput.
	lockfile := self lockfileFor: nil.
	self outputPath ifNotNil: [ :path |
			lockfile writeTo: path asFileReference.
			self printLine: 'lock script written to ' , path asFileReference fullName ]
]

{ #category : #private }
MPinCommand >> lockfileFor: aBaselineName [
	"Answer the lockfile to use: with --locked the one on disk, else an updated one. With
	--locked it must have a commit for every request of aBaselineName, or of every baseline
	if that is nil."

	| lockfile |
	self isLocked ifFalse: [
		^ self lockUsing: (self projectLock lockerWith: self resolver) ].
	self projectLock checkUpToDateFor: aBaselineName.
	lockfile := self projectLock lockfile.
	self printWarnings: lockfile warnings.
	self printLine: self projectLock file fullName , ' is up to date, '
		, lockfile entries size printString , ' baseline(s)'.
	^ lockfile
]

{ #category : #private }
MPinCommand >> lockUsing: aLocker [
	"Lock the project, write metacello.lock if it changed, print the changes, and answer the
	MPinLockfile."

	| previous lockfile changes |
	previous := self projectLock lockfile.
	lockfile := self projectLock lockUsing: aLocker.
	self projectLock write: lockfile.
	changes := lockfile changesFrom: previous.
	changes do: [ :each | self printLine: each ].
	self printWarnings: lockfile warnings.
	self printLine: lockfile entries size printString , ' baseline(s) locked in '
		, self projectLock file fullName , ', ' , changes size printString , ' change(s)'.
	^ lockfile
]

{ #category : #accessing }
MPinCommand >> optionAt: aName [
	"Answer the value of --name=value or --name value, or nil."

	| prefix index |
	prefix := aName , '='.
	arguments do: [ :each |
		(each beginsWith: prefix) ifTrue: [ ^ each allButFirst: prefix size ] ].
	index := arguments indexOf: aName.
	^ (index between: 1 and: arguments size - 1)
		  ifTrue: [ arguments at: index + 1 ]
		  ifFalse: [ nil ]
]

{ #category : #accessing }
MPinCommand >> optionsWithValue [

	^ #( '--output' '--package' '--baseline' '--lockfile' )
]

{ #category : #commands }
MPinCommand >> outdated [

	| occurrences outdated failed |
	occurrences := self project outdatedWith: self resolver.
	self report: (MPinReport on: occurrences).
	outdated := occurrences count: [ :each | each isOutdated ].
	failed := occurrences count: [ :each | each hasFailed ].
	outdated + failed > 0 ifTrue: [
			self fail: outdated printString , ' outdated, ' , failed printString
				, ' failed baseline reference(s)' ].
	self printLine: 'every pinned baseline with a ref comment is up to date'
]

{ #category : #accessing }
MPinCommand >> outputPath [
	"Answer where to write the lock script, or nil for no script."

	^ self optionAt: '--output'
]

{ #category : #accessing }
MPinCommand >> packageName [
	"Answer Name in --package Name or --package Name@ref, or nil for every package."

	^ (self optionAt: '--package') ifNotNil: [ :package | package copyUpTo: $@ ]
]

{ #category : #accessing }
MPinCommand >> packageRef [
	"Answer ref in --package Name@ref, or nil for the newest version."

	| package |
	package := self optionAt: '--package'.
	^ (package notNil and: [ package includes: $@ ]) ifTrue: [ package copyAfter: $@ ]
]

{ #category : #commands }
MPinCommand >> pin [

	| occurrences |
	occurrences := self project pinWith: self resolver.
	self report: (MPinReport on: occurrences).
	(occurrences anySatisfy: [ :each | each hasFailed ]) ifTrue: [
		self fail: 'some references could not be pinned' ]
]

{ #category : #accessing }
MPinCommand >> positionalArguments [
	"Answer the arguments that are neither options nor values of optionsWithValue."

	| result skipNext |
	result := OrderedCollection new.
	skipNext := false.
	arguments do: [ :each |
			skipNext
				ifTrue: [ skipNext := false ]
				ifFalse: [
						skipNext := self optionsWithValue includes: each.
						(each beginsWith: '--') ifFalse: [ result add: each ] ] ].
	^ result
]

{ #category : #printing }
MPinCommand >> printLine: aString [

	stdout
		nextPutAll: aString;
		lf;
		flush
]

{ #category : #printing }
MPinCommand >> printUsage [

	self usage lines do: [ :each | self printLine: each ]
]

{ #category : #printing }
MPinCommand >> printWarnings: aCollection [

	aCollection do: [ :each | self printLine: 'WARNING: ' , each ]
]

{ #category : #accessing }
MPinCommand >> project [

	^ MPinDirectoryProject on:
		  (self positionalArguments at: 2 ifAbsent: [ 'src' ]) asFileReference
]

{ #category : #accessing }
MPinCommand >> projectLock [

	projectLock ifNotNil: [ ^ projectLock ].
	projectLock := MPinProjectLock on: self project.
	(self optionAt: '--lockfile') ifNotNil: [ :path |
			self checkFolderOf: path asFileReference for: '--lockfile'.
			projectLock file: path asFileReference ].
	^ projectLock
]

{ #category : #printing }
MPinCommand >> report: aReport [

	(String streamContents: [ :stream | aReport printReferencesOn: stream ]) lines do: [
		:each | self printLine: each ]
]

{ #category : #accessing }
MPinCommand >> resolver [

	^ resolver ifNil: [ resolver := MPinResolver default ]
]

{ #category : #accessing }
MPinCommand >> resolver: aResolver [

	resolver := aResolver
]

{ #category : #running }
MPinCommand >> run [
	"Answer nil or the failure message. An MPinError (missing directory, GitHub error)
	becomes the message; other errors are bugs and keep their stack trace."

	^ [
		  self checkArguments.
		  self perform: self commandName asSymbol.
		  nil ]
		  on: MPinError
		  do: [ :error | error return: error messageText ]
]

{ #category : #initialization }
MPinCommand >> setArguments: anArray stdout: aStream [

	arguments := anArray asArray.
	stdout := aStream
]

{ #category : #testing }
MPinCommand >> shouldSaveImage [

	^ shouldSaveImage ifNil: [ false ]
]

{ #category : #private }
MPinCommand >> sourceToLoad [
	"Answer the MPinBaselineSource to load: the one named with --baseline, or the only one."

	| sources names |
	sources := self project sources.
	sources ifEmpty: [ ^ self fail: 'no BaselineOf* found' ].
	names := sources collect: [ :each | each name ].
	(self optionAt: '--baseline') ifNotNil: [ :name |
			^ sources
				  detect: [ :each | each name = name ]
				  ifNone: [ self fail: 'no BaselineOf' , name , ' found' ] ].
	names asSet size = 1 ifFalse: [
		^ self fail: 'choose one with --baseline Name; found: ' , (', ' join: names) ].
	^ sources first
]

{ #category : #commands }
MPinCommand >> update [
	"With a metacello.lock for this directory, move the commits in it and leave the baselines
	alone. Otherwise move the pins in the baselines. A lock file for a directory that is gone
	is for this one moved: updateLock fails then and says how to fix the file."

	(self projectLock isForProject or: [ self projectLock isForMovedProject ]) ifTrue: [
		^ self updateLock ].
	(self optionAt: '--lockfile') ifNotNil: [
			self fail: 'no lock file for this directory at ' , self projectLock file fullName
				, '; run metacello-pin lock' ].
	self updatePins
]

{ #category : #private }
MPinCommand >> updateLock [

	| locker pinned |
	locker := self projectLock lockerWith: self resolver.
	self packageName
		ifNil: [ locker updateAll ]
		ifNotNil: [ :name | locker update: name to: self packageRef ].
	self lockUsing: locker.
	self packageName ifNotNil: [ ^ self ].
	pinned := self project occurrences count: [ :each | each canBeUpdated ].
	pinned > 0 ifTrue: [
			self printLine: pinned printString
				, ' reference(s) have a SHA in the baseline and did not move' ]
]

{ #category : #private }
MPinCommand >> updatePins [

	| updater occurrences |
	updater := MPinUpdater resolver: self resolver.
	updater projectName: self packageName.
	self packageRef ifNotNil: [ :ref | updater ref: ref ].
	occurrences := self project updateWith: updater.
	self report: (MPinReport on: occurrences) changesOnly.
	(occurrences anySatisfy: [ :each | each hasFailed ]) ifTrue: [
		self fail: 'some references could not be updated' ].
	self printLine: (occurrences count: [ :each | each wasChanged ]) printString
		, ' reference(s) updated'
]

{ #category : #printing }
MPinCommand >> usage [

	^ 'Usage:
  metacello-pin check [dir]   list references; exit 1 if one is unpinned
  metacello-pin pin [dir]     replace refs in the BaselineOf* files with commit SHAs
  metacello-pin lock [dir] [--locked] [--output file.st]
                              write metacello.lock, keeping the commits already in it;
                              --locked writes nothing and fails if it is out of date;
                              --output also writes a script that works without this tool
  metacello-pin load [dir] [--locked] [--baseline Name]
                              lock, load the project at the locked commits, and save the
                              image; --baseline chooses one if dir has several
  metacello-pin outdated [dir]
                              list newer versions of pinned refs; exit 1 if any
  metacello-pin update [dir] [--package Name[@ref]]
                              with a metacello.lock: lock what the refs point at now;
                              without: move every pinned ref to its newest version.
                              --package moves only Name, to ref if given

dir defaults to src. A ref is the branch, tag or SHA after : in a github:// URL.
metacello.lock is in the root of the git repository. If the repository has several projects,
choose a file for each the first time: lock app/src --lockfile app/metacello.lock'
]
