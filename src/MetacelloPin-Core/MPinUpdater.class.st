"
I move pinned references to other versions, newer ones by default.

By default each one goes to the newest version `MPinUpdateFinder` offers, except moved
tags. To narrow that:
- `projectName:` touches only the references of that project.
- `ref:` targets that tag or branch instead, even an older one.
- `update:of:` moves one `MPinOccurrence` to an `MPinUpdate` without using the network; the
  GUI passes the selected row and version.

The new ref goes into the comment after the string for `outdated` to find.
"
Class {
	#name : #MPinUpdater,
	#superclass : #MPinRewriter,
	#instVars : [
		'projectName',
		'ref',
		'update',
		'target'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #private }
MPinUpdater >> newestUpdateFor: anOccurrence [
	"Answer nil if there is none. This also records the result of the check."

	(MPinUpdateFinder resolver: resolver) check: anOccurrence.
	^ anOccurrence updates detect: [ :each | each isAutomatic ] ifNone: [ nil ]
]

{ #category : #private }
MPinUpdater >> outcomeOf: anUpdate for: anOccurrence [

	^ MPinChangeOutcome
		  status: 'updated'
		  note: (anOccurrence originalRef ifNil: [ anOccurrence pinnedSha first: 7 ]) , ' -> '
			  , anUpdate description
]

{ #category : #accessing }
MPinUpdater >> projectName: aString [

	projectName := aString
]

{ #category : #accessing }
MPinUpdater >> ref: aString [
	"aString comes from the command line or the GUI and becomes part of an API URL, so
	signal MPinError unless it is a safe ref name."

	(MPinReference isSafeName: aString) ifFalse: [
		^ MPinError signal: 'not a valid ref: ' , aString ].
	ref := aString
]

{ #category : #private }
MPinUpdater >> stopOf: anOccurrence [

	^ anOccurrence replacementStop
]

{ #category : #accessing }
MPinUpdater >> update: anUpdate of: anOccurrence [

	update := anUpdate.
	target := anOccurrence
]

{ #category : #private }
MPinUpdater >> updateFor: anOccurrence [

	| choice |
	choice := update ifNil: [
		          ref ifNil: [ self newestUpdateFor: anOccurrence ] ifNotNil: [
				          MPinUpdate
					          label: ref
					          sha: (resolver resolve: (anOccurrence reference withRef: ref))
					          kind: #ref ] ].
	^ (choice notNil and: [
		   choice sha = anOccurrence pinnedSha and: [ choice label = anOccurrence originalRef ] ])
		  ifTrue: [ nil ]
		  ifFalse: [ choice ]
]

{ #category : #testing }
MPinUpdater >> wants: anOccurrence [

	^ anOccurrence canBeUpdated and: [
		  (projectName isNil or: [ anOccurrence projectName = projectName ]) and: [
			  target isNil or: [ anOccurrence isSameReferenceAs: target ] ] ]
]
