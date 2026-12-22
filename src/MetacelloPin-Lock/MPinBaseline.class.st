"
I am one of the baselines of the project itself, the ones on disk: its name without
`BaselineOf`, and what it asks for, including what it inherits from another baseline there.
"
Class {
	#name : #MPinBaseline,
	#superclass : #Object,
	#instVars : [
		'name',
		'dependencies'
	],
	#category : #'MetacelloPin-Lock'
}

{ #category : #'instance creation' }
MPinBaseline class >> name: aString dependencies: aCollection [

	^ self new
		  setName: aString dependencies: aCollection;
		  yourself
]

{ #category : #accessing }
MPinBaseline >> dependencies [

	^ dependencies
]

{ #category : #accessing }
MPinBaseline >> dependenciesByName [
	"Requests with the same name stay in the order of the baseline."

	^ dependencies sorted: [ :a :b | a name <= b name ]
]

{ #category : #testing }
MPinBaseline >> isSameAs: aBaseline [
	"The order only matters between requests with the same name, where the last one can win."

	^ name = aBaseline name and: [ self dependenciesByName = aBaseline dependenciesByName ]
]

{ #category : #accessing }
MPinBaseline >> name [

	^ name
]

{ #category : #printing }
MPinBaseline >> printOn: aStream [

	aStream
		nextPutAll: 'BaselineOf';
		nextPutAll: name
]

{ #category : #initialization }
MPinBaseline >> setName: aString dependencies: aCollection [

	name := aString.
	dependencies := aCollection asArray
]

{ #category : #'ston-core' }
MPinBaseline >> stonOn: aStonWriter [

	| map |
	map := OrderedDictionary new.
	map
		at: #name put: name;
		at: #dependencies put: dependencies.
	aStonWriter encodeMap: map
]
