"
I load a project into this image as an `MPinLockPlan` says: I lock every entry,
load them, dependencies first, and then load the project itself.

Metacello does not always replace code that is already loaded from another commit, and says
nothing about it. Its registry is no help: it names the new commit as soon as that is
locked. So I ask Iceberg, which records for each package the commit it was loaded from. I
refuse to start when a project has no commit, because Metacello would load any version of it,
or when the image has another commit of a locked project. At the end I check
that every package came from a locked commit. Two entries can be in the same repository, so
either's commit is fine for its packages, and so is the SHA of a single package that a baseline
asks for from there.

When classes are left out because their superclass or a trait is missing, Monticello only
shows a warning. I signal `MPinError` if that happens to the project itself, and keep it in
`warnings` for a dependency.
"
Class {
	#name : #MPinLoader,
	#superclass : #Object,
	#instVars : [
		'warnings'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #private }
MPinLoader >> checkComplete: aPlan [

	aPlan missing ifNotEmpty: [ :missing |
			MPinError signal: 'nothing loaded: not found, or private: '
				, (', ' join: (missing collect: [ :each | each printString ]) asSet asArray sorted) ]
]

{ #category : #private }
MPinLoader >> checkLoaded: anEntry in: aPlan [

	| commits |
	commits := self loadedCommitsOf: anEntry.
	commits ifEmpty: [
			MPinError signal: 'cannot tell from which commit ' , anEntry name
				, ' was loaded; is Iceberg''s Metacello integration off?' ].
	((self lockedCommitsOf: anEntry in: aPlan) includesAll: commits) ifFalse: [
			MPinError signal: anEntry name , ' is loaded from '
				, (', ' join: commits asArray sorted) , ' instead of ' , anEntry sha ]
]

{ #category : #private }
MPinLoader >> checkNotLoadedFromElsewhere: anEntry in: aPlan [

	| others registered |
	others := (self loadedCommitsOf: anEntry) difference:
		          (self lockedCommitsOf: anEntry in: aPlan).
	registered := self registeredRepositoryOf: anEntry name.
	(others isEmpty and: [ registered isNil or: [ registered = anEntry pinnedUrl ] ])
		ifTrue: [ ^ self ].
	MPinError signal: anEntry name , ' is already loaded from '
		, (others ifEmpty: [ registered ] ifNotEmpty: [ ', ' join: others asArray sorted ])
		, ', and Metacello may keep that code. Load into a new image'
]

{ #category : #metacello }
MPinLoader >> getBaseline: aName repository: aString [
	"Read the baseline again, in case the image holds an older copy of it."

	Metacello new
		baseline: aName;
		repository: aString;
		get
]

{ #category : #initialization }
MPinLoader >> initialize [

	super initialize.
	warnings := OrderedCollection new
]

{ #category : #loading }
MPinLoader >> load: aPlan baseline: aName repository: aString [
	"Load the baseline aName from aString with its dependencies at the commits in aPlan, an
	MPinLockPlan for aName. Both passes over the entries are needed; see the comment of
	MPinLockPlan. If a dependency asks for aName itself, lock that too, to the copy in
	aString."

	| entries |
	self checkComplete: aPlan.
	entries := aPlan entries.
	entries do: [ :each | self checkNotLoadedFromElsewhere: each in: aPlan ].
	aPlan requiresRoot ifTrue: [ self lockBaseline: aName repository: aString ].
	entries do: [ :each | self lockBaseline: each name repository: each pinnedUrl ].
	entries do: [ :each |
		warnings addAll: (self missingDefinitionsDuring: [
				 self loadBaseline: each name repository: each pinnedUrl ]) ].
	self getBaseline: aName repository: aString.
	(self missingDefinitionsDuring: [ self loadBaseline: aName repository: aString ])
		ifNotEmpty: [ :messages | MPinError signal: messages first ].
	entries do: [ :each | self checkLoaded: each in: aPlan ]
]

{ #category : #metacello }
MPinLoader >> loadBaseline: aName repository: aString [

	Metacello new
		baseline: aName;
		repository: aString;
		load
]

{ #category : #private }
MPinLoader >> commitOf: aPackage [
	"Only a version that Iceberg loaded knows its commit."

	| version |
	version := aPackage mcWorkingCopy ancestry ancestors ifEmpty: [ nil ] ifNotEmpty: [ :all |
		           all first ].
	^ (version respondsTo: #commit)
		  ifTrue: [ version commit id asString asLowercase ]
		  ifFalse: [ 'an unknown commit' ]
]

{ #category : #metacello }
MPinLoader >> loadedCommitsOf: anEntry [
	"Answer the commits that the loaded packages of anEntry's repository came from."

	| repositories |
	repositories := IceRepository registry select: [ :each |
		                each remotes anySatisfy: [ :remote |
			                (MPinResolver repositoryKeyOfRemote: remote url asString) = anEntry repositoryKey ] ].
	^ repositories flatCollect: [ :each |
		  (each workingCopy packages select: [ :package | package isLoaded ]) collect: [ :package |
			  self commitOf: package ] ] as: Set
]

{ #category : #private }
MPinLoader >> lockedCommitsOf: anEntry in: aPlan [
	"Answer the commits of all entries in the repository of anEntry, and of the packages
	that a baseline asks for from there by SHA."

	^ ((aPlan entries select: [ :each | each repositoryKey = anEntry repositoryKey ])
		   collect: [ :each | each sha ])
	  , ((aPlan packages select: [ :each | each reference repositoryKey = anEntry repositoryKey ])
			   collect: [ :each | each pinnedSha ])
]

{ #category : #metacello }
MPinLoader >> lockBaseline: aName repository: aString [

	Metacello new
		baseline: aName;
		repository: aString;
		lock
]

{ #category : #private }
MPinLoader >> missingDefinitionsDuring: aBlock [
	"Evaluate aBlock and answer the warnings about definitions that Monticello left out."

	| messages |
	messages := OrderedCollection new.
	aBlock
		on: Warning
		do: [ :warning |
				(warning messageText asString includesSubstring: 'You must resolve these dependencies')
					ifTrue: [
							messages add: (' ' join: (warning messageText asString substrings)).
							warning resume ]
					ifFalse: [ warning pass ] ].
	^ messages
]

{ #category : #metacello }
MPinLoader >> registeredRepositoryOf: aName [
	"Answer the repository description Metacello has registered for the baseline aName, or
	nil."

	| registration |
	registration := Metacello registrations
		                detect: [ :each | each projectSpec className = ('BaselineOf' , aName) ]
		                ifNone: [ ^ nil ].
	^ registration projectSpec repositoryDescriptions ifEmpty: [ nil ] ifNotEmpty: [ :all | all first ]
]

{ #category : #accessing }
MPinLoader >> warnings [

	^ warnings
]
