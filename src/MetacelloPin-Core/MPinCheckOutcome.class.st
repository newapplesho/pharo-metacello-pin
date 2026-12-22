"
I hold the versions that `outdated` found for a pinned reference. `ref` is the original ref
in the comment after the SHA, or nil if there is none to compare with.
"
Class {
	#name : #MPinCheckOutcome,
	#superclass : #MPinOutcome,
	#instVars : [
		'ref',
		'updates'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #'instance creation' }
MPinCheckOutcome class >> ref: aString updates: aCollection [

	^ self new
		  setRef: aString updates: aCollection;
		  yourself
]

{ #category : #accessing }
MPinCheckOutcome >> note [
	"Answer a text such as 'v1.2.0 -> v1.4.0 (1a2b3c4), v1.3.0 (5d6e7f8)'."

	| shown |
	ref ifNil: [ ^ 'no ref comment after the SHA, so there is nothing to compare with' ].
	updates ifEmpty: [
			^ ref , ((MPinVersion fromString: ref)
				   ifNil: [ ' has no new commits' ]
				   ifNotNil: [ ' is the newest version' ]) ].
	shown := (updates first: (updates size min: 3)) collect: [ :each | each description ].
	^ ref , ' -> ' , (', ' join: shown) , (updates size > 3
			   ifTrue: [ ', ... (' , updates size printString , ' in all)' ]
			   ifFalse: [ '' ])
]

{ #category : #initialization }
MPinCheckOutcome >> setRef: aString updates: aCollection [

	ref := aString.
	updates := aCollection
]

{ #category : #accessing }
MPinCheckOutcome >> status [

	ref ifNil: [ ^ 'no ref' ].
	^ updates ifEmpty: [ 'up to date' ] ifNotEmpty: [ 'outdated' ]
]

{ #category : #accessing }
MPinCheckOutcome >> updates [

	^ updates
]
