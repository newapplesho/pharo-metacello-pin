"
I choose the commit for each `MPinDependency` while `MPinLocker` walks the tree. Like Cargo, I
change as little as possible:

- A request that the previous lockfile has an entry for keeps that entry.
- `updateAll` and `update:to:` say which projects to resolve again. A branch moves
  to its newest commit. A version tag is not supposed to move, so if it did, I keep the
  commit and add a warning. A ref that looks like a version and is not in the tag list is a
  tag too, unless the host knows a branch of that name.
- A project that does not exist is nil if it is new, and an `MPinError` if it was locked
  before or the user named it, so that nothing disappears from the lockfile.
"
Class {
	#name : #MPinCommitChooser,
	#superclass : #Object,
	#instVars : [
		'resolver',
		'previous',
		'updatesAll',
		'updatedName',
		'updatedRef',
		'foundUpdated',
		'foundPinned',
		'warnings'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #checking }
MPinCommitChooser >> checkUpdated [
	"Signal MPinError if nothing in the tree has the name given to update:to:."

	(updatedName isNil or: [ foundUpdated ]) ifTrue: [ ^ self ].
	foundPinned ifTrue: [
		MPinError signal: updatedName
			, ' has a SHA in every baseline that names it, so the lock cannot move it' ].
	MPinError signal: updatedName , ' is not a locked dependency of this project'
]

{ #category : #choosing }
MPinCommitChooser >> entryFor: aDependency [
	"Answer the previous entry or a new one without dependencies, or nil if the
	project does not exist."

	| old |
	old := previous ifNotNil: [ previous entryFor: aDependency ].
	(self wantsUpdate: aDependency) ifTrue: [ ^ self update: old for: aDependency ].
	^ old ifNil: [ self newEntryFor: aDependency ref: nil ]
]

{ #category : #initialization }
MPinCommitChooser >> initialize [

	super initialize.
	updatesAll := false.
	foundUpdated := false.
	foundPinned := false.
	warnings := OrderedCollection new
]

{ #category : #testing }
MPinCommitChooser >> isUpdating [

	^ updatesAll or: [ updatedName notNil ]
]

{ #category : #private }
MPinCommitChooser >> keepsVersionTagOf: anEntry for: aDependency [
	"Some projects name branches like versions (v3), hence the look at the tag list. The list
	may not have every tag, so a ref that is not in it counts as a branch only if the host says
	so."

	| ref sha |
	ref := anEntry reference ref.
	(MPinVersion fromString: anEntry reference refOrHead) ifNil: [ ^ false ].
	sha := (resolver tagsOf: anEntry reference)
		       detect: [ :each | each key = ref ]
		       ifFound: [ :tag | tag value ]
		       ifNone: [
			       (resolver hasBranch: anEntry reference) ifTrue: [ ^ false ].
			       self resolve: anEntry reference for: aDependency ].
	(sha isNil or: [ sha = anEntry sha ]) ifFalse: [
			warnings add: 'the tag ' , ref , ' of ' , anEntry name , ' moved to ' , sha
				, '; keeping ' , anEntry sha , '. To follow it, run update --package '
				, anEntry name , '@' , ref ].
	^ true
]

{ #category : #testing }
MPinCommitChooser >> mustFind: aDependency [

	^ updatedName = aDependency name or: [
		  previous notNil and: [
			  previous projects anySatisfy: [ :each | each name = aDependency name ] ] ]
]

{ #category : #private }
MPinCommitChooser >> newEntryFor: aDependency ref: aRef [
	"Resolve aRef, or if it is nil, the ref of aDependency."

	| reference sha |
	reference := aDependency reference.
	sha := reference isPinned
		       ifTrue: [ reference ref ]
		       ifFalse: [
				       self
					       resolve: (aRef ifNil: [ reference ] ifNotNil: [ reference withRef: aRef ])
					       for: aDependency ].
	^ sha ifNotNil: [
		  (MPinLockEntry for: aDependency sha: sha)
			  overrideRef: (aRef = reference refOrHead ifFalse: [ aRef ]);
			  yourself ]
]

{ #category : #accessing }
MPinCommitChooser >> previous [

	^ previous
]

{ #category : #accessing }
MPinCommitChooser >> previous: aLockfile [
	"Start from aLockfile, or from nothing if it is nil."

	previous := aLockfile
]

{ #category : #private }
MPinCommitChooser >> resolve: aReference for: aDependency [

	^ [ resolver resolve: aReference ]
		  on: MPinNotFoundError
		  do: [ :error |
				  (self mustFind: aDependency) ifTrue: [ error pass ].
				  nil ]
]

{ #category : #accessing }
MPinCommitChooser >> resolver: aResolver [

	resolver := aResolver
]

{ #category : #updating }
MPinCommitChooser >> update: aName to: aRef [
	"Resolve only the project aName again: to the branch, tag or SHA aRef, or if that is nil,
	to what its ref points at now."

	(aRef isNil or: [ MPinReference isSafeName: aRef ]) ifFalse: [
		^ MPinError signal: 'not a valid ref: ' , aRef ].
	updatedName := aName.
	updatedRef := aRef
]

{ #category : #private }
MPinCommitChooser >> update: anEntry for: aDependency [
	"Answer anEntry, which may be nil, if its commit stays the same."

	| new |
	aDependency reference isPinned ifTrue: [
			foundPinned := true.
			^ anEntry ifNil: [ self newEntryFor: aDependency ref: nil ] ].
	foundUpdated := true.
	(anEntry notNil and: [
		 updatedRef isNil and: [
			 anEntry overrideRef isNil and: [ self keepsVersionTagOf: anEntry for: aDependency ] ] ])
		ifTrue: [
		^ anEntry ].
	new := self newEntryFor: aDependency ref: updatedRef.
	^ (anEntry notNil and: [
		   new sha = anEntry sha and: [ new overrideRef = anEntry overrideRef ] ])
		  ifTrue: [ anEntry ]
		  ifFalse: [ new ]
]

{ #category : #updating }
MPinCommitChooser >> updateAll [
	"Resolve every project again."

	updatesAll := true
]

{ #category : #private }
MPinCommitChooser >> wantsUpdate: aDependency [

	^ updatesAll or: [ updatedName notNil and: [ updatedName = aDependency name ] ]
]

{ #category : #accessing }
MPinCommitChooser >> warnings [

	^ warnings
]
