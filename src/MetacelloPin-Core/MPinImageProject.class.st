"
I am a project read from a baseline class loaded in the image. Pinning and updating recompile the changed
methods in place; commit the result with Iceberg afterwards.
"
Class {
	#name : #MPinImageProject,
	#superclass : #MPinProject,
	#instVars : [
		'baselineClass'
	],
	#category : #'MetacelloPin-Core'
}

{ #category : #'instance creation' }
MPinImageProject class >> on: aBaselineClass [

	^ self new
		  baselineClass: aBaselineClass;
		  yourself
]

{ #category : #accessing }
MPinImageProject >> baselineClass [

	^ baselineClass
]

{ #category : #accessing }
MPinImageProject >> baselineClass: aClass [

	baselineClass := aClass
]

{ #category : #accessing }
MPinImageProject >> occurrences [

	^ self scanner scanClass: baselineClass
]

{ #category : #private }
MPinImageProject >> rewrite: aMethod with: aRewriter [

	| source occurrences newSource |
	source := aMethod sourceCode.
	occurrences := self scanner scanMethodSource: source owner: baselineClass name.
	newSource := aRewriter pinSource: source occurrences: occurrences.
	newSource = source ifFalse: [
		baselineClass compile: newSource classified: aMethod protocolName ].
	^ occurrences
]

{ #category : #private }
MPinImageProject >> rewriteWith: aRewriter [

	^ baselineClass methods flatCollect: [ :each | self rewrite: each with: aRewriter ]
]
