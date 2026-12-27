"
I follow one baseline as Metacello runs it, and answer the references it meets, in that
order.

Metacello sends the selector of the first `<baseline>` method of the class or its
superclasses. If there is none, Metacello stops with an error; I start from `baseline:`
then. A class with neither, such as a superclass that only holds helpers, is not run on its
own, so I answer nothing for it; `hasStartMethod` tells this case. In place of each message
to self or super I put the references of the method it runs, inside the `spec for:do:`
blocks around the message. A method that nothing sends is left out, because Metacello never
runs it.

`className` is the class that Metacello runs. `classes` holds the methods of that class and
of its superclasses, in this order: a collection of `MPinBaselineMethod`s for each class.
"
Class {
	#name : #MPinBaselineRun,
	#superclass : #Object,
	#instVars : [
		'className',
		'classes',
		'runs'
	],
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #'instance creation' }
MPinBaselineRun class >> className: aString classes: aCollection [

	^ self new
		  setClassName: aString classes: aCollection;
		  yourself
]

{ #category : #private }
MPinBaselineRun >> lookUp: aSelector in: aCollection [

	aCollection do: [ :methods |
		methods detect: [ :each | each selector = aSelector ] ifFound: [ :each | ^ each ] ].
	^ nil
]

{ #category : #private }
MPinBaselineRun >> lookUp: aSelector sentTo: aName from: aMethod [
	"Look up the method like Pharo does: for self from the class, for super from the class
	above the one of aMethod."

	| index |
	aName = 'self' ifTrue: [ ^ self lookUp: aSelector in: classes ].
	index := classes findFirst: [ :each | each includes: aMethod ].
	^ self lookUp: aSelector in: (classes allButFirst: index)
]

{ #category : #accessing }
MPinBaselineRun >> maxRuns [
	"Remote baselines are untrusted: a method that sends the same message many times, to
	methods that do the same, would take very long to follow."

	^ 1000
]

{ #category : #testing }
MPinBaselineRun >> hasStartMethod [

	^ (self lookUp: self startSelector in: classes) notNil
]

{ #category : #reading }
MPinBaselineRun >> occurrences [
	"Answer the occurrences Metacello meets, in that order. A class with no method to start
	from, such as a superclass that only holds helpers, has none: it is not run on its own."

	^ (self lookUp: self startSelector in: classes)
		  ifNil: [ #(  ) ]
		  ifNotNil: [ :method | self occurrencesRunBy: method calls: #(  ) ]
]

{ #category : #private }
MPinBaselineRun >> occurrencesRunBy: aMethod calls: aCollection [
	"aCollection are the methods that are running, so that a method that calls itself ends."

	| calls |
	(aCollection includes: aMethod) ifTrue: [ ^ #(  ) ].
	runs := runs + 1.
	runs > self maxRuns ifTrue: [
		MPinError signal: className , ' runs more than ' , self maxRuns printString , ' methods' ].
	calls := aCollection copyWith: aMethod.
	^ aMethod occurrencesCalling: [ :receiver :selector |
		  (self lookUp: selector sentTo: receiver from: aMethod)
			  ifNil: [ #(  ) ]
			  ifNotNil: [ :called | self occurrencesRunBy: called calls: calls ] ]
]

{ #category : #initialization }
MPinBaselineRun >> setClassName: aString classes: aCollection [

	className := aString.
	classes := aCollection asArray.
	runs := 0
]

{ #category : #private }
MPinBaselineRun >> startSelector [

	classes do: [ :methods |
		methods detect: [ :each | each isBaseline ] ifFound: [ :each | ^ each selector ] ].
	^ #baseline:
]
