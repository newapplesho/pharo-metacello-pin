"
I am a stub: I take the place of `MPinLoader` in tests. Instead of sending Metacello
messages I log them, and I remember which commit of each baseline is loaded.
"
Class {
	#name : #MPinStubLoader,
	#superclass : #MPinLoader,
	#instVars : [
		'log',
		'loaded',
		'registered',
		'kept',
		'incomplete'
	],
	#category : #'MetacelloPin-Tests'
}

{ #category : #metacello }
MPinStubLoader >> getBaseline: aName repository: aString [

	log add: 'get ' , aName , ' ' , aString
]

{ #category : #initialization }
MPinStubLoader >> initialize [

	super initialize.
	log := OrderedCollection new.
	loaded := Dictionary new.
	registered := Dictionary new.
	kept := Dictionary new.
	incomplete := Set new
]

{ #category : #accessing }
MPinStubLoader >> keep: aSha for: aName [
	"When told to load aName, end up with the commit aSha, like Metacello when it keeps code."

	kept at: aName put: aSha
]

{ #category : #accessing }
MPinStubLoader >> leaveOutDefinitionsOf: aName [
	"Show Monticello's warning about missing classes when aName is loaded."

	incomplete add: aName
]

{ #category : #metacello }
MPinStubLoader >> loadBaseline: aName repository: aString [

	log add: 'load ' , aName , ' ' , aString.
	(aString beginsWith: 'github://') ifTrue: [
			loaded
				at: aName
				put: (kept at: aName ifAbsent: [ (MPinReference fromString: aString) ref ]) ].
	(incomplete includes: aName) ifTrue: [
			Warning signal: 'This package depends on the following classes:
  Missing
You must resolve these dependencies before you will be able to load these definitions:
  Sample' ]
]

{ #category : #accessing }
MPinStubLoader >> loaded [
	"Answer the loaded commits, by baseline name."

	^ loaded
]

{ #category : #metacello }
MPinStubLoader >> loadedCommitsOf: anEntry [

	^ loaded
		  at: anEntry name
		  ifPresent: [ :sha | Set with: sha ]
		  ifAbsent: [ Set new ]
]

{ #category : #metacello }
MPinStubLoader >> lockBaseline: aName repository: aString [

	log add: 'lock ' , aName , ' ' , aString
]

{ #category : #accessing }
MPinStubLoader >> log [

	^ log
]

{ #category : #accessing }
MPinStubLoader >> registered [
	"Answer the repository descriptions Metacello knows, by baseline name."

	^ registered
]

{ #category : #metacello }
MPinStubLoader >> registeredRepositoryOf: aName [

	^ registered at: aName ifAbsent: [ nil ]
]
