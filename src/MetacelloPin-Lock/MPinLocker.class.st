"
I make an `MPinLockfile`. An `MPinLockWalker` walks the dependency tree and asks me for the
`MPinLockEntry` of each request. My `MPinCommitChooser` picks the commit: the one in the
previous lockfile, or the one the `MPinResolver` answers. For a new commit I read the project's baseline
there (Tonel, else FileTree), so that the walker can go on with its requests.

I walk the tree for the platform of this image (`platformAttributes`). Entries of the
previous lockfile that only another platform needs stay as they are.

I signal `MPinError`, and so leave `metacello.lock` as it was, when a host such as GitHub cannot be
reached or refuses to answer, and when a baseline cannot be read although its project had dependencies
before. Something that does not exist (`MPinNotFoundError`) is only a warning.

A baseline that could not be read in full has a warning in the lockfile. I try to read it again
each time, and keep the entry as it is if that fails.
"
Class {
	#name : #MPinLocker,
	#superclass : #Object,
	#instVars : [
		'resolver',
		'chooser',
		'entries',
		'maxEntries',
		'notFound',
		'platformAttributes'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #'instance creation' }
MPinLocker class >> resolver: aResolver [

	^ self new
		  resolver: aResolver;
		  yourself
]

{ #category : #private }
MPinLocker >> checkNothingLostIn: anEntry [
	"The baseline of anEntry was read only in part. Signal MPinError if that would remove a
	project from the lockfile."

	| names lost |
	self previous ifNil: [ ^ self ].
	names := self lockableNamesIn: { anEntry }.
	lost := (self lockableNamesIn:
		         (self previous projects select: [ :each | each name = anEntry name ])) difference:
		        names.
	lost ifNotEmpty: [
			MPinError signal: anEntry warning , '. Its dependencies '
				, (', ' join: lost asArray sorted)
				, ' would no longer be locked. If that is right, delete metacello.lock and lock again' ]
]

{ #category : #private }
MPinLocker >> entriesForOtherPlatforms: aCollectionOfPlans [
	"Answer the previous entries that nothing on this platform asks for, but that can be
	reached through the requests that do not count here."

	| pending kept |
	self previous ifNil: [ ^ #(  ) ].
	kept := OrderedCollection new.
	pending := aCollectionOfPlans flatCollect: [ :each | each unused ] as: OrderedCollection.
	[ pending isEmpty ] whileFalse: [
			| dependency |
			dependency := pending removeFirst.
			((entries , kept) anySatisfy: [ :each | each isFor: dependency ]) ifFalse: [
					(self previous entryFor: dependency) ifNotNil: [ :entry |
							kept add: entry.
							pending addAll: entry dependencies ] ] ].
	^ kept
]

{ #category : #private }
MPinLocker >> entryFor: aDependency [
	"Answer the entry for aDependency with its own dependencies, or nil if the
	project does not exist. A project that was not found is not asked for again, and counts
	toward maxEntries like one that was."

	| entry |
	entries detect: [ :each | each isFor: aDependency ] ifFound: [ :each | ^ each ].
	(notFound includes: aDependency) ifTrue: [ ^ nil ].
	entries size + notFound size >= maxEntries ifTrue: [
		^ MPinError signal: 'the project has more than ' , maxEntries printString
			  , ' dependencies' ].
	entry := chooser entryFor: aDependency.
	entry ifNil: [
		notFound add: aDependency.
		^ nil ].
	(self previous notNil and: [ self previous projects identityIncludes: entry ])
		ifFalse: [ self readBaselineOf: entry ]
		ifTrue: [ entry warning ifNotNil: [ entry := self readAgain: entry ] ].
	^ entries add: entry
]

{ #category : #private }
MPinLocker >> fetch: aBlock [

	^ [ aBlock value ]
		  on: MPinNotFoundError
		  do: [ nil ]
]

{ #category : #initialization }
MPinLocker >> initialize [

	super initialize.
	chooser := MPinCommitChooser new.
	entries := OrderedCollection new.
	notFound := Set new.
	maxEntries := 500.
	platformAttributes := MPinPlatforms imageAttributes
]

{ #category : #locking }
MPinLocker >> lock: aCollectionOfOccurrences [
	"Lock the baselines that aCollectionOfOccurrences were found in."

	| owners |
	owners := aCollectionOfOccurrences collect: [ :each | each ownerName asString ] as: Set.
	^ self lockBaselines: (owners asArray sorted collect: [ :owner |
			   MPinBaseline
				   name: (owner withoutPrefix: 'BaselineOf')
				   dependencies: (MPinOccurrence dependenciesIn:
						    (aCollectionOfOccurrences select: [ :each |
							     each ownerName asString = owner ])) ])
]

{ #category : #locking }
MPinLocker >> lockBaselines: aCollectionOfBaselines [
	"Answer the lockfile for aCollectionOfBaselines. It is the previous one if that is up to
	date, every baseline could be read and nothing has to be updated."

	| names plans |
	self previous ifNotNil: [ :lockfile |
			lockfile platformAttributes: platformAttributes.
			(chooser isUpdating not and: [
				 (lockfile isUpToDateWith: aCollectionOfBaselines) and: [ lockfile isReadInFull ] ])
				ifTrue: [ ^ lockfile ] ].
	names := (aCollectionOfBaselines collect: [ :each | each name ]) asArray.
	plans := { names } , (names collect: [ :each | { each } ]) collect: [ :roots |
		         MPinLockWalker
			         planFor: roots
			         of: aCollectionOfBaselines
			         platform: platformAttributes
			         entries: [ :each | self entryFor: each ] ].
	chooser checkUpdated.
	^ (MPinLockfile
		   baselines: aCollectionOfBaselines
		   projects: entries , (self entriesForOtherPlatforms: plans))
		  platformAttributes: platformAttributes;
		  notices: chooser warnings;
		  yourself
]

{ #category : #private }
MPinLocker >> lockableNamesIn: aCollectionOfEntries [

	^ aCollectionOfEntries flatCollect: [ :entry |
		  (entry dependencies select: [ :each | each isLockable and: [ each isPackage not ] ])
			  collect: [ :each |
			  each name ] ] as: Set
]

{ #category : #accessing }
MPinLocker >> maxEntries: anInteger [
	"Remote baselines are untrusted, so cap how many projects (and API calls) one lock may
	visit. The default is 500; past it, lock: signals MPinError."

	maxEntries := anInteger
]

{ #category : #private }
MPinLocker >> occurrencesIn: anEntry ifUnreadable: aBlock [
	"Answer the occurrences that Metacello meets in anEntry's baseline at its commit. Evaluate
	aBlock with the reason for each part that cannot be read. Superclasses in the same
	repository are not read."

	| className |
	className := 'BaselineOf' , anEntry name.
	(self fetch: [
		 resolver fetch: anEntry reference baselineNamed: anEntry name at: anEntry sha ])
		ifNotNil: [ :source |
			^ self
				  scan: [
					  self checkSuperclassIn: source.
					  self occurrencesRunIn: className sources: (MPinScanner new tonelMethodSourcesIn: source) ]
				  ifUnreadable: aBlock ].
	(self fetch: [
		 resolver
			 fetchFileTree: anEntry reference
			 baselineNamed: anEntry name
			 at: anEntry sha ]) ifNotNil: [ :sources |
			^ self
				  scan: [
					  self
						  occurrencesRunIn: className
						  sources: (sources collect: [ :each | MPinScanner fileTreeSourceIn: each ]) ]
				  ifUnreadable: aBlock ].
	aBlock value: 'neither Tonel nor FileTree found, or a private repository'.
	^ #(  )
]

{ #category : #private }
MPinLocker >> checkSuperclassIn: aTonelSource [
	"Signal MPinUnparsableMethod if the class in aTonelSource has a superclass other than
	BaselineOf: its specs may come from there, and I do not read it."

	| name |
	name := MPinScanner new superclassNameIn: aTonelSource.
	(name isNil or: [ name = 'BaselineOf' ]) ifTrue: [ ^ self ].
	MPinUnparsableMethod signal: 'its superclass ' , name , ' is not read'
]

{ #category : #private }
MPinLocker >> occurrencesRunIn: aClassName sources: aCollectionOfMethodSources [

	"Only this class is read. If its start method is in a superclass, say so, as for a method
	that cannot be parsed."

	| run |
	run := MPinBaselineRun className: aClassName classes: { (aCollectionOfMethodSources collect: [ :each |
		        MPinBaselineMethod className: aClassName source: each ]) }.
	run hasStartMethod ifFalse: [
		MPinUnparsableMethod signal: aClassName , ' has no <baseline> method' ].
	^ run occurrences
]

{ #category : #accessing }
MPinLocker >> platformAttributes: aCollection [
	"Lock for these platform attributes instead of this image's."

	platformAttributes := aCollection
]

{ #category : #accessing }
MPinLocker >> previous [

	^ chooser previous
]

{ #category : #accessing }
MPinLocker >> previous: aLockfile [
	"Start from aLockfile, or from nothing if it is nil."

	chooser previous: aLockfile
]

{ #category : #private }
MPinLocker >> readAgain: anEntry [
	"Answer a copy of anEntry with what its baseline says now, or anEntry if the baseline
	still cannot be read or the host cannot be reached."

	| copy |
	copy := anEntry copy
		        warning: nil;
		        yourself.
	^ [
		  self readBaselineOf: copy.
		  copy ]
		  on: MPinError
		  do: [ anEntry ]
]

{ #category : #private }
MPinLocker >> readBaselineOf: anEntry [
	"Set the dependencies of anEntry, and its warning if its baseline cannot be read in
	full."

	| problems |
	problems := OrderedCollection new.
	anEntry dependencies: (MPinOccurrence dependenciesIn:
			 (self occurrencesIn: anEntry ifUnreadable: [ :each | problems add: each ])).
	problems ifEmpty: [ ^ self ].
	anEntry warning: 'cannot read all of BaselineOf' , anEntry name , ' at '
		, (anEntry sha first: 7) , ' (' , (', ' join: problems removeDuplicates) , ')'.
	self checkNothingLostIn: anEntry
]

{ #category : #accessing }
MPinLocker >> resolver: aResolver [

	resolver := aResolver.
	chooser resolver: aResolver
]

{ #category : #private }
MPinLocker >> scan: aBlock ifUnreadable: anotherBlock [
	"Skip a method that cannot be parsed. Answer nothing for a file that cannot be parsed."

	^ [
		  aBlock
			  on: MPinUnparsableMethod
			  do: [ :notification |
					  anotherBlock value: notification messageText.
					  notification resume ] ]
		  on: MPinError
		  do: [ :error |
				  anotherBlock value: error messageText.
				  #(  ) ]
]

{ #category : #locking }
MPinLocker >> update: aName to: aRef [

	chooser update: aName to: aRef
]

{ #category : #locking }
MPinLocker >> updateAll [

	chooser updateAll
]
