"
I am a baseline in files on disk. `file` is the Tonel class file or the FileTree class
directory. `siblings` are the sources of the same `MPinDirectoryProject`, one of which may be
my superclass.
"
Class {
	#name : #MPinFileBaselineSource,
	#superclass : #MPinBaselineSource,
	#instVars : [
		'file',
		'siblings'
	],
	#category : #'MetacelloPin-Core-Reading'
}

{ #category : #testing }
MPinFileBaselineSource class >> canRead: aFileReference [

	self subclassResponsibility
]

{ #category : #accessing }
MPinFileBaselineSource class >> formats [
	"Answer my subclasses, in the order their baselines are listed."

	^ { MPinTonelBaselineSource. MPinFileTreeBaselineSource }
]

{ #category : #'instance creation' }
MPinFileBaselineSource class >> on: aFileReference [

	^ self new
		  setFile: aFileReference;
		  yourself
]

{ #category : #accessing }
MPinFileBaselineSource >> location [

	^ file fullName
]

{ #category : #accessing }
MPinFileBaselineSource >> repository [
	"Answer the repository description that loads me from disk."

	self subclassResponsibility
]

{ #category : #testing }
MPinFileBaselineSource >> isBaselineClass [
	"Answer whether my superclasses lead to BaselineOf, or to a baseline outside the project.
	A class whose name starts with BaselineOf can be something else, such as a test."

	^ (self withSuperclassSources last superclassName ifNil: [ '' ]) beginsWith: 'BaselineOf'
]

{ #category : #initialization }
MPinFileBaselineSource >> setFile: aFileReference [

	file := aFileReference.
	siblings := #(  )
]

{ #category : #accessing }
MPinFileBaselineSource >> siblings: aCollection [

	siblings := aCollection
]

{ #category : #accessing }
MPinFileBaselineSource >> superclassName [

	self subclassResponsibility
]

{ #category : #accessing }
MPinFileBaselineSource >> superclassSource [

	| name |
	name := self superclassName.
	^ siblings detect: [ :each | each className = name ] ifNone: [ nil ]
]
