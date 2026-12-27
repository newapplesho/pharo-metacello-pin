"
I press the buttons of `MPinPresenter` without opening its window, on anonymous baseline
classes. `MPinStubResolver` stands in for GitHub.
"
Class {
	#name : #MPinPresenterTest,
	#superclass : #TestCase,
	#category : #'MetacelloPin-Tests'
}

{ #category : #helpers }
MPinPresenterTest >> baselineFrom: aClass source: aMethodSource [

	| class |
	class := aClass newAnonymousSubclass.
	class compile: aMethodSource.
	^ class
]

{ #category : #helpers }
MPinPresenterTest >> part: aName of: aPresenter [

	^ aPresenter readSlotNamed: aName
]

{ #category : #helpers }
MPinPresenterTest >> presenterOn: aClass resolver: aResolver [
	"Answer a presenter with aClass selected."

	| presenter |
	presenter := MPinPresenter new.
	presenter resolver: aResolver.
	(self part: #baselineList of: presenter)
		items: { aClass };
		selectItem: aClass.
	^ presenter
]

{ #category : #tests }
MPinPresenterTest >> testLockIncludesInheritedReferences [

	| parent child presenter |
	parent := self baselineFrom: BaselineOf source: MPinTestFixtures baselineBody.
	child := self baselineFrom: parent source: 'baseline: spec
	<baseline>
	super baseline: spec'.
	presenter := self presenterOn: child resolver: MPinTestFixtures lockResolver.
	presenter lock.
	self assert: ((self part: #lockText of: presenter) text asString includesSubstring:
			 'baseline: ''NeoYAML''')
]

{ #category : #tests }
MPinPresenterTest >> testPinRewritesTheClass [

	| class presenter |
	class := self baselineFrom: BaselineOf source: MPinTestFixtures baselineBody.
	presenter := self presenterOn: class resolver: MPinTestFixtures stubResolver.
	self assert: (self part: #pinButton of: presenter) isEnabled.
	presenter pin.
	self deny: (self part: #pinButton of: presenter) isEnabled.
	self assert:
		((class >> #baseline:) sourceCode includesSubstring: MPinTestFixtures shaB)
]

{ #category : #tests }
MPinPresenterTest >> testUpdateMovesTheSelectedReference [

	| class presenter source |
	class := self baselineFrom: BaselineOf source: MPinTestFixtures pinnedBaselineBody.
	presenter := self presenterOn: class resolver: MPinTestFixtures updateResolver.
	presenter outdated.
	self assert: (self part: #updateButton of: presenter) isEnabled.
	presenter update.
	source := (class >> #baseline:) sourceCode.
	self assert: (source includesSubstring: 'NeoYAML:' , MPinTestFixtures shaC).
	self assert: (source includesSubstring: 'aws-sdk-smalltalk:' , MPinTestFixtures shaB)
]

{ #category : #tests }
MPinPresenterTest >> testLockIsEnabledForInheritedReferences [

	| parent child presenter |
	parent := self baselineFrom: BaselineOf source: MPinTestFixtures baselineBody.
	child := self baselineFrom: parent source: 'baseline: spec
	<baseline>
	super baseline: spec'.
	presenter := self presenterOn: child resolver: MPinTestFixtures lockResolver.
	self assert: (self part: #lockButton of: presenter) isEnabled.
	self assert:
		((self part: #statusLabel of: presenter) label includesSubstring: 'inherited').
	presenter := self presenterOn: (self baselineFrom: BaselineOf source: 'baseline: spec
	<baseline>') resolver: MPinTestFixtures lockResolver.
	self deny: (self part: #lockButton of: presenter) isEnabled
]
