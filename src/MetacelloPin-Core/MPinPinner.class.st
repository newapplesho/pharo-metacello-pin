"
I rewrite baseline sources so that every unpinned GitHub reference in a
`spec baseline:with:` or `spec package:with:` points to a commit SHA, with the original
ref (or the default branch, if there was none) in a trailing comment:

```
spec repository: 'github://owner/project:<sha>/src' ""v1.2.0""
```

I replace the literal by its position in the parsed method, so identical text
elsewhere, comments included, stays untouched. If a reference cannot be resolved, I leave
it as it is and record the error on its occurrence.
"
Class {
	#name : #MPinPinner,
	#superclass : #Object,
	#instVars : [
		'resolver'
	],
	#category : #'MetacelloPin-Core'
}

{ #category : #'instance creation' }
MPinPinner class >> resolver: aResolver [

	^ self new
		  resolver: aResolver;
		  yourself
]

{ #category : #pinning }
MPinPinner >> pin: anOccurrence in: aSource [

	self resolve: anOccurrence.
	anOccurrence resolvedSha ifNil: [ ^ aSource ].
	^ aSource
		  copyReplaceFrom: anOccurrence sourceStart
		  to: anOccurrence sourceStop
		  with: anOccurrence pinnedLiteral
]

{ #category : #pinning }
MPinPinner >> pinSource: aSource occurrences: aCollection [
	"Pin the occurrences in aCollection that are not pinned yet and answer the new source.
	Replace from the end backward so that earlier positions stay valid."

	| pending |
	pending := (aCollection select: [ :each | each needsPin ]) sorted: [ :a :b |
		           a sourceStart > b sourceStart ].
	^ pending inject: aSource into: [ :source :each | self pin: each in: source ]
]

{ #category : #private }
MPinPinner >> resolve: anOccurrence [

	[
		anOccurrence refLabel: (resolver refLabelFor: anOccurrence reference).
		anOccurrence resolvedSha: (resolver resolve: anOccurrence reference) ]
		on: Error
		do: [ :error | anOccurrence errorMessage: error messageText ]
]

{ #category : #accessing }
MPinPinner >> resolver: aResolver [

	resolver := aResolver
]
