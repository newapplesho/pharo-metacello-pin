"
I am one line of a dependency graph: a baseline asks for the project `name` at
`repository`, a description such as `github://svenvc/NeoJSON:master/repository`.

`platforms` are the `spec for:` blocks around the request, an `MPinPlatforms`. `notLocked` is
nil, or the reason why `lock` cannot fix my version, such as a host that is not supported.
`isPackage` tells a single package (`spec package:with:`) from a project, which may have the
same name. Its version is fixed only if the baseline names it by SHA.

A scan finds `MPinOccurrence`s, which also know their place in the source, and
`MPinOccurrence>>asDependency` answers me. I am a value: equal if I ask for the same.
"
Class {
	#name : #MPinDependency,
	#superclass : #Object,
	#instVars : [
		'name',
		'repository',
		'platforms',
		'notLocked',
		'isPackage'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #'instance creation' }
MPinDependency class >> name: aString repository: anotherString [

	^ self new
		  name: aString;
		  repository: anotherString;
		  yourself
]

{ #category : #comparing }
MPinDependency >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ name = anObject name and: [
		  repository = anObject repository and: [
			  self platforms = anObject platforms and: [
				  notLocked = anObject notLocked and: [ self isPackage = anObject isPackage ] ] ] ]
]

{ #category : #testing }
MPinDependency >> appliesTo: aCollectionOfAttributes [

	^ self platforms appliesTo: aCollectionOfAttributes
]

{ #category : #comparing }
MPinDependency >> hash [

	^ name hash bitXor: repository hash
]

{ #category : #testing }
MPinDependency >> isLockable [

	^ notLocked isNil
]

{ #category : #testing }
MPinDependency >> isPackage [

	^ isPackage ifNil: [ false ]
]

{ #category : #accessing }
MPinDependency >> isPackage: aBoolean [

	isPackage := aBoolean
]

{ #category : #accessing }
MPinDependency >> name [

	^ name
]

{ #category : #accessing }
MPinDependency >> name: aString [

	name := aString
]

{ #category : #accessing }
MPinDependency >> notLocked [

	^ notLocked
]

{ #category : #accessing }
MPinDependency >> notLocked: aString [

	notLocked := aString
]

{ #category : #accessing }
MPinDependency >> platforms [

	^ platforms ifNil: [ platforms := MPinPlatforms blocks: #(  ) ]
]

{ #category : #accessing }
MPinDependency >> platforms: aPlatforms [

	platforms := aPlatforms
]

{ #category : #printing }
MPinDependency >> printOn: aStream [

	aStream
		nextPutAll: name;
		space;
		nextPutAll: repository
]

{ #category : #accessing }
MPinDependency >> pinnedSha [
	"Answer the SHA in my repository, or nil if it has none."

	| reference |
	reference := self reference.
	^ reference isPinned ifTrue: [ reference ref asLowercase ]
]

{ #category : #accessing }
MPinDependency >> reference [

	^ MPinReference fromString: repository
]

{ #category : #accessing }
MPinDependency >> repository [

	^ repository
]

{ #category : #accessing }
MPinDependency >> repository: aString [

	repository := aString
]

{ #category : #accessing }
MPinDependency >> specificityOn: aCollectionOfAttributes [

	^ self platforms specificityOn: aCollectionOfAttributes
]

{ #category : #'ston-core' }
MPinDependency >> stonOn: aStonWriter [

	| map |
	map := OrderedDictionary new.
	map
		at: #name put: name;
		at: #repository put: repository.
	self platforms isEmpty ifFalse: [
		map at: #for put: (self platforms blocks collect: [ :each | ' ' join: each ]) ].
	self isPackage ifTrue: [ map at: #package put: true ].
	notLocked ifNotNil: [ map at: #notLocked put: notLocked ].
	aStonWriter encodeMap: map
]
