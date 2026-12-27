"
I am one version a reference can be pinned to: a ref name (`label`), the commit SHA it
points at now, and a `kind`:
- `#ref`, the tag or branch that the user or the baseline names;
- `#tag`, a tag with a higher version than the pinned one;
- `#branch`, the pinned branch, which has new commits;
- `#movedTag`, the pinned tag itself, now at another commit. Tags should not move, so this
  may be an upstream mistake or an attack, and `update` takes me only when asked by name
  or in the GUI.
"
Class {
	#name : #MPinUpdate,
	#superclass : #Object,
	#instVars : [
		'label',
		'sha',
		'kind'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #'instance creation' }
MPinUpdate class >> label: aString sha: aSha kind: aSymbol [

	^ self new setLabel: aString sha: aSha kind: aSymbol
]

{ #category : #printing }
MPinUpdate >> description [
	"Answer a text such as 'v1.3.0 (1a2b3c4)', for the note column and the GUI."

	| short |
	short := sha first: 7.
	kind = #movedTag ifTrue: [ ^ label , ' moved to ' , short , ' (WARNING: a tag moved)' ].
	kind = #branch ifTrue: [ ^ label , ' moved to ' , short ].
	^ label , ' (' , short , ')'
]

{ #category : #testing }
MPinUpdate >> isAutomatic [
	"Answer whether update may pick me without being asked to: false for a moved tag."

	^ kind ~= #movedTag
]

{ #category : #accessing }
MPinUpdate >> kind [

	^ kind
]

{ #category : #accessing }
MPinUpdate >> label [

	^ label
]

{ #category : #printing }
MPinUpdate >> printOn: aStream [

	aStream nextPutAll: self description
]

{ #category : #initialization }
MPinUpdate >> setLabel: aString sha: aSha kind: aSymbol [

	label := aString.
	sha := aSha.
	kind := aSymbol
]

{ #category : #accessing }
MPinUpdate >> sha [

	^ sha
]
