"
I am a baseline class loaded in the image. Rewriting recompiles the changed methods in place.
"
Class {
	#name : #MPinImageBaselineSource,
	#superclass : #MPinBaselineSource,
	#instVars : [
		'baselineClass'
	],
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #'instance creation' }
MPinImageBaselineSource class >> on: aBaselineClass [

	^ self new
		  setClass: aBaselineClass;
		  yourself
]

{ #category : #accessing }
MPinImageBaselineSource >> className [

	^ baselineClass name asString
]

{ #category : #accessing }
MPinImageBaselineSource >> methods [

	^ baselineClass methods collect: [ :each | self methodFrom: each sourceCode ]
]

{ #category : #private }
MPinImageBaselineSource >> rewrite: aMethod with: aRewriter [

	| source occurrences newSource |
	source := aMethod sourceCode.
	occurrences := (self methodFrom: source) occurrences.
	newSource := aRewriter pinSource: source occurrences: occurrences.
	newSource = source ifFalse: [
		baselineClass compile: newSource classified: aMethod protocolName ].
	^ occurrences
]

{ #category : #rewriting }
MPinImageBaselineSource >> rewriteWith: aRewriter [

	^ baselineClass methods flatCollect: [ :each | self rewrite: each with: aRewriter ]
]

{ #category : #initialization }
MPinImageBaselineSource >> setClass: aClass [

	baselineClass := aClass
]

{ #category : #accessing }
MPinImageBaselineSource >> superclassSource [

	^ (baselineClass superclass inheritsFrom: BaselineOf) ifTrue: [
		  self class on: baselineClass superclass ]
]
