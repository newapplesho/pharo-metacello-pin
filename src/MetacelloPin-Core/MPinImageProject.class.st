"
I am a project with one baseline class loaded in the image. Pinning and updating recompile the
changed methods in place; commit the result with Iceberg afterwards.
"
Class {
	#name : #MPinImageProject,
	#superclass : #MPinProject,
	#instVars : [
		'baselineClass'
	],
	#category : #'MetacelloPin-Core-Reading'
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
MPinImageProject >> sources [

	^ { (MPinImageBaselineSource on: baselineClass) }
]
