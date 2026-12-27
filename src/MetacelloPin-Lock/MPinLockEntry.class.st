"
I am a project in `metacello.lock`: what a baseline asks for and the commit it got.

- `reference` is the request: a repository with a branch, a tag, a SHA or nothing.
- `sha` is the commit. I stay valid for every `MPinDependency` with the same name and
  request (`isFor:`), and `lock` keeps my commit as long as one exists.
- `overrideRef` is the ref that `update --package Name@ref` chose instead, or nil.
- `dependencies` are the requests in my baseline at that commit, for every platform.
- `warning` says what could not be read of that baseline, or is nil.

Two entries can have the same name, when baselines ask for different versions on different
platforms. `MPinLockPlan` chooses one.
"
Class {
	#name : #MPinLockEntry,
	#superclass : #Object,
	#instVars : [
		'name',
		'reference',
		'sha',
		'overrideRef',
		'dependencies',
		'warning'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #'instance creation' }
MPinLockEntry class >> for: aDependency sha: aString [

	^ self new
		  name: aDependency name;
		  reference: aDependency reference;
		  sha: aString;
		  yourself
]

{ #category : #accessing }
MPinLockEntry >> dependencies [

	^ dependencies ifNil: [ #(  ) ]
]

{ #category : #accessing }
MPinLockEntry >> dependencies: aCollection [

	dependencies := aCollection asArray
]

{ #category : #accessing }
MPinLockEntry >> description [
	"Answer my ref and short SHA, such as 'master (11e274d)'."

	^ (overrideRef ifNil: [ self refLabel ]) , ' (' , (sha first: 7) , ')'
]

{ #category : #testing }
MPinLockEntry >> isFor: aDependency [

	^ name = aDependency name and: [ reference url = aDependency repository ]
]

{ #category : #accessing }
MPinLockEntry >> name [

	^ name
]

{ #category : #accessing }
MPinLockEntry >> name: aString [

	name := aString
]

{ #category : #accessing }
MPinLockEntry >> overrideRef [

	^ overrideRef
]

{ #category : #accessing }
MPinLockEntry >> overrideRef: aString [

	overrideRef := aString
]

{ #category : #accessing }
MPinLockEntry >> pinnedUrl [

	^ reference pinnedTo: sha
]

{ #category : #printing }
MPinLockEntry >> print: aCommand requiredBy: aString on: aStream [
	"Print my Metacello statement, ending with aCommand (#lock or #load). A comment gives the
	original ref and the baseline that requires me."

	aStream
		nextPutAll: 'Metacello new';
		lf;
		tab;
		nextPutAll: 'baseline: ';
		print: name;
		nextPut: $;;
		lf;
		tab;
		nextPutAll: 'repository: ';
		print: self pinnedUrl;
		space;
		nextPutAll:
			(MPinOccurrence commentFor: self refLabel , ', required by ' , aString);
		nextPut: $;;
		lf;
		tab;
		nextPutAll: aCommand;
		nextPut: $.;
		lf
]

{ #category : #printing }
MPinLockEntry >> printOn: aStream [

	aStream
		nextPutAll: name;
		space;
		nextPutAll: self description
]

{ #category : #accessing }
MPinLockEntry >> repositoryKey [

	^ reference repositoryKey
]

{ #category : #accessing }
MPinLockEntry >> refLabel [

	^ reference isPinned
		  ifTrue: [ 'pinned' ]
		  ifFalse: [ reference refOrHead ]
]

{ #category : #accessing }
MPinLockEntry >> reference [

	^ reference
]

{ #category : #accessing }
MPinLockEntry >> reference: aReference [

	reference := aReference
]

{ #category : #accessing }
MPinLockEntry >> sha [

	^ sha
]

{ #category : #accessing }
MPinLockEntry >> sha: aString [

	sha := aString
]

{ #category : #'ston-core' }
MPinLockEntry >> stonOn: aStonWriter [

	| map |
	map := OrderedDictionary new.
	map
		at: #name put: name;
		at: #repository put: reference url;
		at: #commit put: sha.
	overrideRef ifNotNil: [ map at: #overriddenBy put: overrideRef ].
	warning ifNotNil: [ map at: #warning put: warning ].
	map at: #dependencies put: self dependencies.
	aStonWriter encodeMap: map
]

{ #category : #accessing }
MPinLockEntry >> warning [

	^ warning
]

{ #category : #accessing }
MPinLockEntry >> warning: aString [

	warning := aString
]
