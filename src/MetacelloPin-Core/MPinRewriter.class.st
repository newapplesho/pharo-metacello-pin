"
I am the abstract way to give references other commits in the source of a method. My
subclasses say which references they want (`wants:`) and which commit each one gets
(`updateFor:`).

I replace a string by its position in the parsed method, so identical text elsewhere, comments
included, stays untouched. If there is no answer for a reference, I leave it as it is and
record the failure on its occurrence.
"
Class {
	#name : #MPinRewriter,
	#superclass : #Object,
	#instVars : [
		'resolver'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #'instance creation' }
MPinRewriter class >> resolver: aResolver [

	^ self new
		  resolver: aResolver;
		  yourself
]

{ #category : #private }
MPinRewriter >> outcomeOf: anUpdate for: anOccurrence [
	"Answer the MPinOutcome that describes the change."

	self subclassResponsibility
]

{ #category : #rewriting }
MPinRewriter >> pinSource: aSource occurrences: aCollection [
	"Answer aSource with the occurrences I want rewritten. Replace from the end backward so
	that earlier positions stay valid."

	| wanted |
	wanted := (aCollection select: [ :each | self wants: each ]) sorted: [ :a :b |
		          a sourceStart > b sourceStart ].
	^ wanted inject: aSource into: [ :source :each | self rewrite: each in: source ]
]

{ #category : #accessing }
MPinRewriter >> resolver: aResolver [

	resolver := aResolver
]

{ #category : #private }
MPinRewriter >> rewrite: anOccurrence in: aSource [

	| update |
	update := [ self updateFor: anOccurrence ]
		          on: MPinError
		          do: [ :error |
				          anOccurrence failWith: error messageText.
				          nil ].
	update ifNil: [ ^ aSource ].
	anOccurrence outcome: (self outcomeOf: update for: anOccurrence).
	^ aSource
		  copyReplaceFrom: anOccurrence sourceStart
		  to: (self stopOf: anOccurrence)
		  with: (anOccurrence literalFor: update)
]

{ #category : #private }
MPinRewriter >> stopOf: anOccurrence [
	"Answer the position of the last character to replace."

	self subclassResponsibility
]

{ #category : #private }
MPinRewriter >> updateFor: anOccurrence [
	"Answer the MPinUpdate for anOccurrence, or nil to leave it as it is."

	self subclassResponsibility
]

{ #category : #testing }
MPinRewriter >> wants: anOccurrence [

	self subclassResponsibility
]
