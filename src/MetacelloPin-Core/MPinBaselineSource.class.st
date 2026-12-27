"
I am the code of one `BaselineOf` class, wherever it is: a Tonel file
(`MPinTonelBaselineSource`), a FileTree directory (`MPinFileTreeBaselineSource`) or a class in
the image (`MPinImageBaselineSource`). My subclasses read the methods and write them back;
an `MPinProject` is a collection of us.
"
Class {
	#name : #MPinBaselineSource,
	#superclass : #Object,
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #accessing }
MPinBaselineSource >> className [

	self subclassResponsibility
]

{ #category : #accessing }
MPinBaselineSource >> location [
	"Answer where I am, for messages."

	^ self className
]

{ #category : #private }
MPinBaselineSource >> methodFrom: aMethodSource [

	^ MPinBaselineMethod className: self className source: aMethodSource
]

{ #category : #accessing }
MPinBaselineSource >> methods [
	"Answer an MPinBaselineMethod for each of my methods."

	self subclassResponsibility
]

{ #category : #accessing }
MPinBaselineSource >> name [
	"Answer the name of the baseline, without BaselineOf."

	^ self className withoutPrefix: 'BaselineOf'
]

{ #category : #accessing }
MPinBaselineSource >> occurrences [

	^ self methods flatCollect: [ :each | each occurrences ]
]

{ #category : #reading }
MPinBaselineSource >> occurrencesRead [
	"Answer the occurrences that Metacello meets when it runs me, in that order. See
	MPinBaselineRun."

	^ (MPinBaselineRun
		   className: self className
		   classes: (self withSuperclassSources collect: [ :each | each methods ])) occurrences
]

{ #category : #printing }
MPinBaselineSource >> printOn: aStream [

	super printOn: aStream.
	aStream
		space;
		nextPutAll: self className
]

{ #category : #rewriting }
MPinBaselineSource >> rewriteWith: aRewriter [
	"Rewrite my methods with aRewriter (an MPinRewriter) and answer my occurrences, with
	what aRewriter recorded on them."

	self subclassResponsibility
]

{ #category : #accessing }
MPinBaselineSource >> superclassSource [
	"Answer the source of my superclass, or nil if it is BaselineOf or not in the project."

	self subclassResponsibility
]

{ #category : #private }
MPinBaselineSource >> withSuperclassSources [
	"Stop if a class comes back: files can say that two classes inherit from each other."

	| sources next |
	sources := OrderedCollection with: self.
	[
		next := sources last superclassSource.
		next isNil or: [ sources anySatisfy: [ :each | each className = next className ] ] ]
		whileFalse: [ sources add: next ].
	^ sources
]
