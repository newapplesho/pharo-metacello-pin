"
I move pinned references to other versions, newer ones by default, through the same
`pinSource:occurrences:` as `MPinPinner`, so `MPinProject>>rewriteWith:` can use either.
If choosing a version fails, I leave the reference as it is and record the error on its
occurrence.

By default each one goes to the newest version `MPinUpdateFinder` offers, except moved
tags. To narrow that:
- `projectName:` touches only the references of that project.
- `ref:` targets that tag or branch instead, even an older one.
- `update:` applies that `MPinUpdate` without asking GitHub; the GUI passes the selected
  version.

The new ref goes into the comment after the string for `outdated` to find.
"
Class {
	#name : #MPinUpdater,
	#superclass : #Object,
	#instVars : [
		'resolver',
		'finder',
		'projectName',
		'ref',
		'update'
	],
	#category : #'MetacelloPin-Core'
}

{ #category : #'instance creation' }
MPinUpdater class >> resolver: aResolver [

	^ self new
		  resolver: aResolver;
		  yourself
]

{ #category : #private }
MPinUpdater >> choiceFor: anOccurrence [
	"Answer the update to apply to anOccurrence, or nil to leave it as it is."

	update ifNotNil: [ ^ update ].
	ref ifNotNil: [
			^ MPinUpdate
				  label: ref
				  sha: (resolver resolve: (anOccurrence reference withRef: ref))
				  kind: #tag ].
	finder check: anOccurrence.
	^ anOccurrence updates
		  ifNil: [ nil ]
		  ifNotNil: [ :updates | updates detect: [ :each | each isAutomatic ] ifNone: [ nil ] ]
]

{ #category : #rewriting }
MPinUpdater >> pinSource: aSource occurrences: aCollection [
	"Replace from the end backward so that earlier positions stay valid."

	| pending |
	pending := (aCollection select: [ :each | self wants: each ]) sorted: [ :a :b |
		           a sourceStart > b sourceStart ].
	^ pending inject: aSource into: [ :source :each | self update: each in: source ]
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

{ #category : #accessing }
MPinUpdater >> resolver: aResolver [

	resolver := aResolver.
	finder := MPinUpdateFinder resolver: aResolver
]

{ #category : #private }
MPinUpdater >> update: anOccurrence in: aSource [

	| choice |
	choice := [ self choiceFor: anOccurrence ]
		          on: Error
		          do: [ :error |
				          anOccurrence errorMessage: error messageText.
				          nil ].
	choice ifNil: [ ^ aSource ].
	(choice sha = anOccurrence pinnedSha and: [ choice label = anOccurrence originalRef ])
		ifTrue: [ ^ aSource ].
	anOccurrence appliedUpdate: choice.
	^ aSource
		  copyReplaceFrom: anOccurrence sourceStart
		  to: anOccurrence replacementStop
		  with: (anOccurrence updatedLiteral: choice)
]

{ #category : #accessing }
MPinUpdater >> update: anUpdate [

	update := anUpdate
]

{ #category : #private }
MPinUpdater >> wants: anOccurrence [

	^ anOccurrence canBeUpdated and: [
		  projectName isNil or: [ anOccurrence projectName = projectName ] ]
]
