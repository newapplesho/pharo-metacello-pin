"
I find the versions a pinned reference can move to, starting from the original ref that
`pin` leaves in the comment after the SHA (see `MPinPinner`).

If that ref is a version (`MPinVersion`), I offer every tag of the repository with a
higher version, newest first, and also the pinned tag itself if it now points at another
commit. Otherwise I treat the ref as a branch and offer the commit it points at now, if
that differs from the pin. A reference without a ref comment gets no updates.
"
Class {
	#name : #MPinUpdateFinder,
	#superclass : #Object,
	#instVars : [
		'resolver'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #'instance creation' }
MPinUpdateFinder class >> resolver: aResolver [

	^ self new
		  resolver: aResolver;
		  yourself
]

{ #category : #private }
MPinUpdateFinder >> branchUpdatesFor: anOccurrence ref: aRef [

	| sha |
	sha := resolver resolve: (anOccurrence reference withRef: aRef).
	^ sha = anOccurrence pinnedSha
		  ifTrue: [ #(  ) ]
		  ifFalse: [ { (MPinUpdate label: aRef sha: sha kind: #branch) } ]
]

{ #category : #checking }
MPinUpdateFinder >> check: anOccurrence [
	"Record the versions anOccurrence can move to, or the failure. Leave it alone if it cannot
	be updated."

	anOccurrence canBeUpdated ifFalse: [ ^ self ].
	[
		anOccurrence outcome: (MPinCheckOutcome
				 ref: anOccurrence originalRef
				 updates: (self updatesFor: anOccurrence)) ]
		on: MPinError
		do: [ :error | anOccurrence failWith: error messageText ]
]

{ #category : #accessing }
MPinUpdateFinder >> resolver: aResolver [

	resolver := aResolver
]

{ #category : #private }
MPinUpdateFinder >> tagUpdatesFor: anOccurrence version: aVersion [
	"Answer the tags newer than aVersion, newest first, followed by the pinned tag itself if
	it moved."

	| tags newer updates |
	tags := resolver tagsOf: anOccurrence reference.
	newer := (tags
		          collect: [ :each | (MPinVersion fromString: each key) -> each value ]
		          thenSelect: [ :each | each key notNil and: [ aVersion < each key ] ])
		         sorted: [ :a :b | b key < a key ].
	updates := (newer collect: [ :each |
		            MPinUpdate label: each key name sha: each value kind: #tag ])
		           asOrderedCollection.
	tags
		detect: [ :each | each key = aVersion name and: [ each value ~= anOccurrence pinnedSha ] ]
		ifFound: [ :moved |
		updates add: (MPinUpdate label: moved key sha: moved value kind: #movedTag) ].
	^ updates asArray
]

{ #category : #checking }
MPinUpdateFinder >> updatesFor: anOccurrence [

	| ref version |
	ref := anOccurrence originalRef ifNil: [ ^ #(  ) ].
	version := MPinVersion fromString: ref.
	^ version
		  ifNil: [ self branchUpdatesFor: anOccurrence ref: ref ]
		  ifNotNil: [ self tagUpdatesFor: anOccurrence version: version ]
]
