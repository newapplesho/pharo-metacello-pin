"
I am a version number read from a tag name such as `v1.2.3`, `1.2` or `V2`: one to four
dot-separated numbers with an optional leading `v`, compared numerically (`v1.10.0` is
newer than `v1.9.0`). For other names, such as `v1.0.0-rc1` or `release-2`,
`fromString:` answers nil: `outdated` never offers such a tag as a newer version, and
treats such a pinned ref like a branch.
"
Class {
	#name : #MPinVersion,
	#superclass : #Magnitude,
	#instVars : [
		'name',
		'numbers'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #'instance creation' }
MPinVersion class >> fromString: aString [
	"Answer the version aString names, or nil if it is not a plain version."

	| digits parts |
	aString isEmptyOrNil ifTrue: [ ^ nil ].
	digits := ('vV' includes: aString first)
		          ifTrue: [ aString allButFirst ]
		          ifFalse: [ aString ].
	parts := digits splitOn: $..
	((parts size between: 1 and: 4) and: [
		 parts allSatisfy: [ :each |
			 (each size between: 1 and: 9) and: [ each allSatisfy: [ :char | char isDigit ] ] ] ])
		ifFalse: [ ^ nil ].
	^ self new setName: aString numbers: (parts collect: [ :each | each asNumber ]) asArray
]

{ #category : #comparing }
MPinVersion >> < aVersion [

	| mine theirs |
	1 to: (numbers size max: aVersion numbers size) do: [ :index |
			mine := numbers at: index ifAbsent: [ 0 ].
			theirs := aVersion numbers at: index ifAbsent: [ 0 ].
			mine = theirs ifFalse: [ ^ mine < theirs ] ].
	^ false
]

{ #category : #comparing }
MPinVersion >> = anObject [

	^ self class = anObject class and: [ (self < anObject) not and: [ (anObject < self) not ] ]
]

{ #category : #comparing }
MPinVersion >> hash [
	"Ignore trailing zeros, since 1.2 and 1.2.0 are equal."

	| significant |
	significant := numbers size.
	[ significant > 0 and: [ (numbers at: significant) = 0 ] ] whileTrue: [
		significant := significant - 1 ].
	^ (numbers first: significant) hash
]

{ #category : #accessing }
MPinVersion >> name [

	^ name
]

{ #category : #accessing }
MPinVersion >> numbers [

	^ numbers
]

{ #category : #printing }
MPinVersion >> printOn: aStream [

	aStream nextPutAll: name
]

{ #category : #initialization }
MPinVersion >> setName: aString numbers: anArray [

	name := aString.
	numbers := anArray
]
