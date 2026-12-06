"
I run one `metacello-pin` command: `check`, `pin`, `lock`, `outdated`, `update` or `help`.

`MPinCommandLineHandler` (Pharo 12 and 13) and `MPinClapCommand` (Pharo 14 and later) give me the
arguments and an output stream. They exit with status 0 when `run` answers nil and 1 when
it answers a failure message.
"
Class {
	#name : #MPinCommand,
	#superclass : #Object,
	#instVars : [
		'arguments',
		'stdout'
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
	self report: occurrences.
	unpinned := occurrences select: [ :each | each needsPin ].
	unpinned ifNotEmpty: [
		^ unpinned size printString , ' unpinned baseline reference(s)' ].
	self printLine:
		occurrences size printString , ' reference(s), no unpinned GitHub baseline'.
	^ nil
]

{ #category : #commands }
MPinCommand >> lock [

	| lockfile output |
	lockfile := self project lockWith: self resolver.
	output := self outputPath asFileReference.
	lockfile writeTo: output.
	lockfile warnings do: [ :each | self printLine: 'WARNING: ' , each ].
	self printLine:
		lockfile entries size printString , ' baseline(s) locked in ' , output fullName.
	^ nil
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

	^ #( '--output' '--package' )
]

{ #category : #commands }
MPinCommand >> outdated [

	| occurrences outdated failed |
	occurrences := self project outdatedWith: self resolver.
	self report: occurrences.
	outdated := occurrences count: [ :each | each isOutdated ].
	failed := occurrences count: [ :each | each errorMessage notNil ].
	(outdated > 0 or: [ failed > 0 ]) ifTrue: [
			^ outdated printString , ' outdated, ' , failed printString
			  , ' failed baseline reference(s)' ].
	self printLine: 'every pinned GitHub baseline with a ref comment is up to date'.
	^ nil
]

{ #category : #accessing }
MPinCommand >> outputPath [

	^ (self optionAt: '--output') ifNil: [ 'metacello.lock.st' ]
]

{ #category : #commands }
MPinCommand >> pin [

	| occurrences |
	occurrences := self project pinWith: self resolver.
	self report: occurrences.
	^ (occurrences anySatisfy: [ :each | each errorMessage notNil ])
		  ifTrue: [ 'some references could not be pinned' ]
		  ifFalse: [ nil ]
]

{ #category : #accessing }
MPinCommand >> positionalArguments [
	"Answer the arguments that are neither options nor the values of --output and --package."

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

{ #category : #accessing }
MPinCommand >> project [

	^ MPinDirectoryProject on:
		  (self positionalArguments at: 2 ifAbsent: [ 'src' ]) asFileReference
]

{ #category : #printing }
MPinCommand >> report: aCollection [
	"MPinReport prints the same lines for project outdated and the other Playground
	shortcuts."

	(String streamContents: [ :stream |
		 (MPinReport on: aCollection) printReferencesOn: stream ]) lines do: [ :each |
		self printLine: each ]
]

{ #category : #accessing }
MPinCommand >> resolver [

	^ MPinGitHubResolver new
]

{ #category : #running }
MPinCommand >> run [
	"Answer nil or the failure message. An MPinError (missing directory, GitHub error)
	becomes the message; other errors are bugs and keep their stack trace."

	^ [ self runCommand ]
		  on: MPinError
		  do: [ :error | error return: error messageText ]
]

{ #category : #running }
MPinCommand >> runCommand [

	| command |
	command := self positionalArguments
		           ifEmpty: [ 'help' ]
		           ifNotEmpty: [ :args | args first ].
	command = 'check' ifTrue: [ ^ self check ].
	command = 'pin' ifTrue: [ ^ self pin ].
	command = 'lock' ifTrue: [ ^ self lock ].
	command = 'outdated' ifTrue: [ ^ self outdated ].
	command = 'update' ifTrue: [ ^ self update ].
	self printUsage.
	^ command = 'help'
		  ifTrue: [ nil ]
		  ifFalse: [ 'unknown command: ' , command ]
]

{ #category : #initialization }
MPinCommand >> setArguments: anArray stdout: aStream [

	arguments := anArray asArray.
	stdout := aStream
]

{ #category : #printing }
MPinCommand >> usage [

	^ 'Usage:
  metacello-pin check [dir]   list references; exit 1 if a GitHub baseline is unpinned
  metacello-pin pin [dir]     replace GitHub refs in the BaselineOf* files with commit SHAs
  metacello-pin lock [dir] [--output file]
                              write a lock script (default: metacello.lock.st)
  metacello-pin outdated [dir]
                              list newer versions of pinned refs; exit 1 if any
  metacello-pin update [dir] [--package Name[@ref]]
                              move every pinned ref to its newest version;
                              --package moves only Name, to ref if given

dir defaults to src. A ref is the branch, tag or SHA after : in a github:// URL.
Run lock again after update.'
]

{ #category : #commands }
MPinCommand >> update [

	| occurrences |
	occurrences := self project updateWith: self updater.
	self report: (occurrences select: [ :each |
			 each appliedUpdate notNil or: [ each errorMessage notNil ] ]).
	(occurrences anySatisfy: [ :each | each errorMessage notNil ]) ifTrue: [
		^ 'some references could not be updated' ].
	self printLine: (occurrences count: [ :each | each appliedUpdate notNil ]) printString
		, ' reference(s) updated'.
	^ nil
]

{ #category : #accessing }
MPinCommand >> updater [
	"Answer the updater for --package Name or --package Name@ref."

	| updater package |
	updater := MPinUpdater resolver: self resolver.
	package := (self optionAt: '--package') ifNil: [ ^ updater ].
	updater projectName: (package copyUpTo: $@).
	(package includes: $@) ifTrue: [ updater ref: (package copyAfter: $@) ].
	^ updater
]
