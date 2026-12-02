"
I lock a whole dependency tree, breadth-first, starting from the occurrences (the
`spec repository:` sends) of the root project. For each GitHub baseline I resolve the
commit, read the baseline's source at that commit (Tonel, else FileTree) and queue its
dependencies. When two baselines ask for the same project at different commits, the first
one visited wins and I add a conflict warning.

References in `spec for: ... do:` blocks for platforms outside `platformAttributes` (by
default this image's) are skipped. Metacello cannot lock a `spec package: ... with:` from
another repository; I warn about those unless they are pinned.

I also record which project requires which, so the lock file can load dependencies first.
"
Class {
	#name : #MPinLocker,
	#superclass : #Object,
	#instVars : [
		'resolver',
		'entries',
		'warnings',
		'queue',
		'maxEntries',
		'dependencies',
		'platformAttributes',
		'skipped'
	],
	#category : #'MetacelloPin-Core'
}

{ #category : #'instance creation' }
MPinLocker class >> resolver: aResolver [

	^ self new
		  resolver: aResolver;
		  yourself
]

{ #category : #private }
MPinLocker >> checkConflict: anOccurrence [

	| entry sha |
	entry := entries at: anOccurrence projectName.
	sha := self shaFor: anOccurrence.
	(sha isNil or: [ sha = entry sha ]) ifTrue: [ ^ self ].
	self warn:
		'conflict: ' , anOccurrence projectName , ' requested at ' , sha , ' by '
		, (anOccurrence requiredBy ifNil: [ 'root' ]) , '; keeping ' , entry sha
]

{ #category : #private }
MPinLocker >> enqueueDependenciesOf: anEntry [

	| occurrences |
	occurrences := self remoteOccurrencesOf: anEntry.
	occurrences ifNil: [
			^ self warn: 'cannot read BaselineOf' , anEntry name , ' at '
				  , (anEntry sha first: 7)
				  ,
				  ' (neither Tonel nor FileTree found, or a private repository); its dependencies are not locked' ].
	occurrences do: [ :each | queue add: (each requiredBy: anEntry name) ]
]

{ #category : #private }
MPinLocker >> fetch: aBlock [

	^ [ aBlock value ]
		  on: Error
		  do: [ nil ]
]

{ #category : #private }
MPinLocker >> entryFor: anOccurrence sha: aSha [

	^ MPinLockEntry new
		  name: anOccurrence projectName;
		  reference: anOccurrence reference;
		  sha: aSha;
		  refLabel: (self refLabelFor: anOccurrence);
		  requiredBy: anOccurrence requiredBy;
		  yourself
]

{ #category : #initialization }
MPinLocker >> initialize [

	super initialize.
	entries := OrderedDictionary new.
	warnings := OrderedCollection new.
	queue := OrderedCollection new.
	dependencies := Dictionary new.
	maxEntries := 500.
	skipped := OrderedCollection new.
	platformAttributes := self class imagePlatformAttributes
]

{ #category : #accessing }
MPinLocker class >> imagePlatformAttributes [
	"Answer the platform attributes of this image, the symbols that Metacello matches
	against spec for: blocks, such as #(#common
	#squeakCommon #pharo #'pharo13.x' #'pharo13.0.x'). Smalltalk image
	metacelloPlatformAttributes is gone from Pharo 14 on; asking a Metacello project works
	on Pharo 12 to 15."

	^ { #common } , MetacelloMCBaselineProject new platformAttributes
]

{ #category : #accessing }
MPinLocker >> platformAttributes [

	^ platformAttributes
]

{ #category : #accessing }
MPinLocker >> platformAttributes: aCollection [
	"Lock for these platform attributes instead of this image's."

	platformAttributes := aCollection
]

{ #category : #private }
MPinLocker >> add: aName inLoadOrderTo: anOrder visited: aSet [
	"Add the entry for aName to anOrder after its dependencies, depth-first. aSet holds the
	visited names and breaks dependency cycles."

	(aSet includes: aName) ifTrue: [ ^ self ].
	aSet add: aName.
	(dependencies at: aName ifAbsent: [ #(  ) ]) do: [ :each |
			(entries includesKey: each) ifTrue: [
				self add: each inLoadOrderTo: anOrder visited: aSet ] ].
	anOrder add: (entries at: aName)
]

{ #category : #private }
MPinLocker >> entriesInLoadOrder [

	| order visited |
	order := OrderedCollection new.
	visited := Set new.
	entries keysDo: [ :each | self add: each inLoadOrderTo: order visited: visited ].
	^ order
]

{ #category : #private }
MPinLocker >> recordDependencyOf: anOccurrence [

	| required |
	anOccurrence requiredBy ifNil: [ ^ self ].
	required := dependencies
		            at: anOccurrence requiredBy
		            ifAbsentPut: [ OrderedCollection new ].
	(required includes: anOccurrence projectName) ifFalse: [
		required add: anOccurrence projectName ]
]

{ #category : #accessing }
MPinLocker >> maxEntries: anInteger [
	"Remote baselines are untrusted, so cap how many projects (and API calls) one lock may
	visit. The default is 500; past it, lock: stops and adds a warning."

	maxEntries := anInteger
]

{ #category : #locking }
MPinLocker >> lock: aCollectionOfOccurrences [

	queue addAll: aCollectionOfOccurrences.
	[ queue isEmpty or: [ entries size >= maxEntries ] ] whileFalse: [
		self visit: queue removeFirst ].
	queue ifNotEmpty: [
			self warn:
				'stopped after ' , maxEntries printString , ' baselines; the rest is not locked' ].
	^ (MPinLockfile entries: self entriesInLoadOrder warnings: warnings)
		  skipped: skipped;
		  yourself
]

{ #category : #private }
MPinLocker >> refLabelFor: anOccurrence [

	^ anOccurrence isPinned
		  ifTrue: [ 'pinned' ]
		  ifFalse: [ anOccurrence reference refOrHead ]
]

{ #category : #accessing }
MPinLocker >> resolver: aResolver [

	resolver := aResolver
]

{ #category : #private }
MPinLocker >> remoteOccurrencesOf: anEntry [
	"Answer the occurrences in anEntry's baseline at its commit, or nil if neither a Tonel
	nor a FileTree source can be fetched. If the source cannot be parsed, add a warning and
	answer an empty collection."

	| source |
	source := self fetch: [
		          resolver fetch: anEntry reference baselineNamed: anEntry name at: anEntry sha ].
	source ifNotNil: [ ^ self scanRemote: [ MPinScanner new scanTonelString: source ] ].
	source := self fetch: [
		          resolver
			          fetchFileTree: anEntry reference
			          baselineNamed: anEntry name
			          at: anEntry sha ].
	source ifNotNil: [
			^ self scanRemote: [
				  source flatCollect: [ :each |
					  MPinScanner new
						  scanFileTreeMethod: each
						  owner: 'BaselineOf' , anEntry name ] ] ].
	^ nil
]

{ #category : #private }
MPinLocker >> scanRemote: aBlock [

	^ [ aBlock value ]
		  on: Error
		  do: [ :error |
				  self warn: 'cannot parse remote baseline: ' , error messageText.
				  #(  ) ]
]

{ #category : #private }
MPinLocker >> skip: anOccurrence [

	skipped add: anOccurrence location , ' ' , (anOccurrence projectName ifNil: [ '-' ])
		, ' (for ' , anOccurrence platformLabel , ')'
]

{ #category : #private }
MPinLocker >> shaFor: anOccurrence [

	anOccurrence isPinned ifTrue: [ ^ anOccurrence reference ref ].
	^ [ resolver resolve: anOccurrence reference ]
		  on: Error
		  do: [ :error |
				  self warn:
					  'cannot resolve ' , anOccurrence reference url , ': ' , error messageText.
				  nil ]
]

{ #category : #private }
MPinLocker >> visit: anOccurrence [

	| sha entry |
	(anOccurrence appliesTo: platformAttributes) ifFalse: [ ^ self skip: anOccurrence ].
	anOccurrence isPinnable ifFalse: [ ^ self warnUnsupported: anOccurrence ].
	anOccurrence isPackage ifTrue: [ ^ self warnPackage: anOccurrence ].
	self recordDependencyOf: anOccurrence.
	(entries includesKey: anOccurrence projectName) ifTrue: [
		^ self checkConflict: anOccurrence ].
	sha := self shaFor: anOccurrence.
	sha ifNil: [ ^ self ].
	entry := self entryFor: anOccurrence sha: sha.
	entries at: entry name put: entry.
	self enqueueDependenciesOf: entry
]

{ #category : #private }
MPinLocker >> warn: aString [

	warnings add: aString
]

{ #category : #private }
MPinLocker >> warnPackage: anOccurrence [
	"Metacello locks projects, not packages, so the lock script cannot fix a package from
	another repository. A pinned one is fixed already."

	anOccurrence isPinned ifTrue: [ ^ self ].
	self warn: 'not locked: ' , anOccurrence location , ' package ' , anOccurrence projectName
		, ' from ' , anOccurrence reference url
		, ' (Metacello cannot lock a package; pin it in its baseline)'
]

{ #category : #private }
MPinLocker >> warnUnsupported: anOccurrence [

	self warn: 'not locked: ' , anOccurrence location , ' '
		, (anOccurrence projectName ifNil: [ '-' ]) , ' (' , anOccurrence unsupportedReason
		, ')'
]
