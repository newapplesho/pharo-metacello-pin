"
I am the references a command looked at, printed the way the CLI prints them: one line per
reference with its status, then its note (the newer versions, the new SHA or the error)
indented on the next line. The shortcuts of `MPinProject`, such as `project outdated`,
answer me, so Print it in a Playground shows the same text as the CLI. `occurrences`
answers the `MPinOccurrence` objects themselves.
"
Class {
	#name : #MPinReport,
	#superclass : #Object,
	#instVars : [
		'occurrences'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #'instance creation' }
MPinReport class >> on: aCollection [

	^ self new
		  setOccurrences: aCollection;
		  yourself
]

{ #category : #accessing }
MPinReport >> changesOnly [
	"Answer a report with only the references that changed or failed."

	^ self class on: (occurrences select: [ :each | each wasChanged or: [ each hasFailed ] ])
]

{ #category : #accessing }
MPinReport >> occurrences [

	^ occurrences
]

{ #category : #printing }
MPinReport >> printOn: aStream [
	"Say so when there is nothing to list, for example after updatePackage: with a name
	the baselines do not have; an empty Print it would look like a failure."

	occurrences ifEmpty: [ ^ aStream nextPutAll: 'no references' ].
	self printReferencesOn: aStream
]

{ #category : #printing }
MPinReport >> printReferencesOn: aStream [
	"Print each reference and, indented on the next line, its note. The CLI prints this."

	occurrences do: [ :each |
		aStream
			print: each;
			cr.
		each note ifNotEmpty: [ :note |
			aStream
				nextPutAll: '    ';
				nextPutAll: note;
				cr ] ]
]

{ #category : #initialization }
MPinReport >> setOccurrences: aCollection [

	occurrences := aCollection
]
